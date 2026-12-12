import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/providers/url_opener_provider.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/whatsapp_chat.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact_message.dart';
import 'package:lions_club_points/features/gamification/domain/entities/pending_wait.dart';
import 'package:lions_club_points/features/gamification/presentation/providers/board_contact_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AppButton,
        AppButtonSize,
        AppButtonVariant,
        AppIcons,
        AppListTile,
        AppRadius,
        AppSheetHeader,
        AppSpacing,
        AppTone,
        AppToneContext,
        ThemeContext,
        showAppBottomSheet;

/// Next to a pending attendance of the member: how long it waits for the approval and, when someone of the board has
/// a WhatsApp, the button that opens the chat with them. Nothing while the wait is shorter than
/// [PendingWait.minWaitDaysForNotice] or the attendance is not pending.
// REQ-086
class PendingWaitNotice extends ConsumerWidget {
  const PendingWaitNotice({required this.attendance, required this.activityName, super.key});

  final Attendance attendance;

  /// Name of the activity of [attendance], used in the ready message.
  final String activityName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Checked first, so a settled attendance does not even ask for the club clock or the board.
    if (attendance.status != AttendanceStatus.pending || attendance.createdAt == null) {
      return const SizedBox.shrink();
    }
    final timeZone = ref.watch(memberTimeZoneProvider).value ?? ClubTimeZone.saoPaulo;
    final days = PendingWait.daysWaiting(attendance: attendance, now: ref.watch(nowProvider), timeZone: timeZone);
    if (days == null || days < PendingWait.minWaitDaysForNotice) return const SizedBox.shrink();

    // REQ-086: nobody of the board with WhatsApp shows only the notice, without the button
    final contacts = ref.watch(boardContactsProvider).value ?? const <BoardContact>[];
    final tone = context.tone(AppTone.warning);
    return Container(
      key: GamificationKeys.pendingWait(attendance.id),
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(color: tone.container, borderRadius: BorderRadius.circular(AppRadius.small)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(AppIcons.hourglass.regular, size: AppSpacing.s16, color: tone.onContainer),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: Text(S.pendingWait(days), style: context.text.bodyMedium?.copyWith(color: tone.onContainer)),
              ),
            ],
          ),
          // The button grows in once the board is known, instead of popping in. `AnimatedSize` does not accept a
          // zero duration, so reduced motion skips it.
          if (context.reduceMotion)
            _talkButton(context, ref, contacts)
          else
            AnimatedSize(
              duration: context.motion.medium,
              alignment: Alignment.topLeft,
              child: _talkButton(context, ref, contacts),
            ),
        ],
      ),
    );
  }

  Widget _talkButton(BuildContext context, WidgetRef ref, List<BoardContact> contacts) {
    if (contacts.isEmpty) return const SizedBox(width: double.infinity);
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.s8),
      child: AppButton(
        key: GamificationKeys.talkToBoard(attendance.id),
        label: S.talkToBoard,
        variant: AppButtonVariant.outline,
        size: AppButtonSize.small,
        onPressed: () => _talkToBoard(context, ref, contacts),
      ),
    );
  }

  /// One person: the chat opens right away. Two or more: the member picks one in a sheet.
  // REQ-086
  Future<void> _talkToBoard(BuildContext context, WidgetRef ref, List<BoardContact> contacts) async {
    unawaited(HapticFeedback.lightImpact());
    if (contacts.length == 1) return _openChat(context, ref, contacts.single);
    // Not awaited: the button would keep its spinner while the sheet is open.
    unawaited(
      showAppBottomSheet<void>(
        context,
        builder: (sheetContext) => SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppSheetHeader(title: S.talkToBoardSheetTitle),
              for (final contact in contacts)
                AppListTile(
                  key: GamificationKeys.boardContactOption(contact.memberId),
                  title: contact.fullName,
                  leading: Icon(AppIcons.whatsapp.regular),
                  onTap: () {
                    Navigator.pop(sheetContext);
                    unawaited(_openChat(context, ref, contact));
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Opens the WhatsApp chat with [contact], with the ready message; a plain warning when it does not open.
  // REQ-086
  Future<void> _openChat(BuildContext context, WidgetRef ref, BoardContact contact) async {
    bool opened;
    try {
      final access = await ref.read(myMemberAccessProvider.future);
      final message = BoardContactMessage.build(
        boardName: contact.fullName,
        memberName: access?.memberName ?? '',
        activityName: activityName,
        day: attendance.day,
      );
      opened = await ref.read(urlOpenerProvider)(WhatsAppChat.uriFor(contact.whatsApp, text: message));
    } on Exception {
      opened = false;
    }
    if (!opened && context.mounted) showDone(context, S.talkToBoardFailed);
  }
}
