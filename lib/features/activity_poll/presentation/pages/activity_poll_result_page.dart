import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/providers/url_opener_provider.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/copy_to_clipboard.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/core/utils/phone_call.dart';
import 'package:lions_club_points/core/utils/whatsapp_chat.dart';
import 'package:lions_club_points/core/utils/whatsapp_share.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/widgets/poll_answer_form.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AnimatedCount,
        AnimatedProgressBar,
        AppButton,
        AppButtonSize,
        AppButtonVariant,
        AppIcon,
        AppIconRole,
        AppIconView,
        AppIcons,
        AppRadius,
        AppSheetHeader,
        AppSpacing,
        StaggeredEntrance,
        ThemeContext,
        showAppBottomSheet,
        StackOnLargeText;

/// Answers to the poll of one activity, as the board sees them.
// REQ-067
class ActivityPollResultPage extends ConsumerWidget {
  const ActivityPollResultPage({super.key, required this.activityId});

  final String activityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppScaffold(
    key: ActivityPollResultKeys.page,
    title: S.pollResultTitle,
    body: AsyncView(
      value: ref.watch(pollResultProvider(activityId)),
      onRetry: () => ref.invalidate(pollResultProvider(activityId)),
      data: (result) => _ResultContent(activityId: activityId, result: result),
    ),
  );
}

class _ResultContent extends StatelessWidget {
  const _ResultContent({required this.activityId, required this.result});

  final String activityId;
  final PollResult result;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(AppSpacing.s16),
    children: [
      // REQ-067: one total for the whole event, never a count per day
      StaggeredEntrance(
        index: 0,
        enabled: true,
        child: _TotalBanner(
          total: result.totalPeople,
          answered: result.entries.length - result.withoutResponse.length,
          members: result.entries.length,
        ),
      ),
      const SizedBox(height: AppSpacing.s12),
      _ShareLinkActions(activityId: activityId),
      for (final (index, day) in result.days.indexed) ...[
        const SizedBox(height: AppSpacing.s16),
        StaggeredEntrance(
          index: index + 1,
          enabled: true,
          child: _DaySection(activityId: activityId, result: result, day: day),
        ),
      ],
      const SizedBox(height: AppSpacing.s24),
      StaggeredEntrance(
        index: result.days.length + 1,
        enabled: true,
        child: _NoResponseSection(activityId: activityId, result: result),
      ),
    ],
  );
}

class _TotalBanner extends StatelessWidget {
  const _TotalBanner({required this.total, required this.answered, required this.members});

  final int total;

  /// How far the whole event is: members who answered, out of [members]. Never a count per day (REQ-067).
  final int answered;
  final int members;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppSpacing.s16),
    decoration: BoxDecoration(color: context.colors.primaryContainer, borderRadius: AppRadius.all),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            AppIconView(AppIcons.users, color: context.colors.onPrimaryContainer),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              // REQ-069: the total changes when the board marks an answer, so the number counts to the new one
              child: AnimatedCount(
                key: ActivityPollResultKeys.total,
                value: total,
                format: (value) => S.pollTotalPeople(value.toInt()),
                style: context.text.headlineSmall?.copyWith(color: context.colors.onPrimaryContainer),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s12),
        AnimatedProgressBar(
          value: members == 0 ? 0 : answered / members,
          color: context.colors.primary,
          backgroundColor: context.colors.surface,
          semanticsLabel: S.pollAnsweredCount(answered, members),
        ),
        const SizedBox(height: AppSpacing.s8),
        AnimatedCount(
          key: ActivityPollResultKeys.answeredCount,
          value: answered,
          format: (value) => S.pollAnsweredCount(value.toInt(), members),
          style: context.text.bodyLarge?.copyWith(color: context.colors.onPrimaryContainer),
        ),
      ],
    ),
  );
}

/// "Copiar link" and "Enviar link": the board passes the poll link on to the members, usually in the club group.
// REQ-070
class _ShareLinkActions extends ConsumerWidget {
  const _ShareLinkActions({required this.activityId});

  final String activityId;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Wrap(
    spacing: AppSpacing.s8,
    runSpacing: AppSpacing.s8,
    children: [
      AppButton(
        key: ActivityPollResultKeys.copyLink,
        label: S.copyLink,
        variant: AppButtonVariant.outline,
        size: AppButtonSize.small,
        onPressed: () => _copy(context, ref),
      ),
      AppButton(
        key: ActivityPollResultKeys.sendLink,
        label: S.sendLink,
        variant: AppButtonVariant.outline,
        size: AppButtonSize.small,
        onPressed: () => _send(context, ref),
      ),
    ],
  );

  /// The text that goes to the members: the event name and the public link of its poll.
  Future<String> _message(WidgetRef ref) async {
    // Already loaded: the result on screen was built from it.
    final activity = await ref.read(activityByIdProvider(activityId).future);
    return S.pollShareMessage(activity.name, Routes.toMemberActivityPollLink(AppConfig.publicHost, activityId));
  }

  Future<void> _copy(BuildContext context, WidgetRef ref) async {
    final message = await _message(ref);
    if (context.mounted) await copyToClipboard(context, message, successMessage: S.pollLinkCopied);
  }

  /// Opens WhatsApp with the message ready, so the board picks the club group; a plain warning when it fails.
  Future<void> _send(BuildContext context, WidgetRef ref) async {
    bool opened;
    try {
      opened = await ref.read(urlOpenerProvider)(WhatsAppShare.uriFor(await _message(ref)));
    } on Exception {
      opened = false;
    }
    if (!opened && context.mounted) showProblem(context, S.pollLinkSendFailed);
  }
}

/// Who goes and who does not go on one day, in alphabetical order (REQ-067).
class _DaySection extends StatelessWidget {
  const _DaySection({required this.activityId, required this.result, required this.day});

  final String activityId;
  final PollResult result;
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final going = result.goingOn(day);
    final notGoing = result.notGoingOn(day);
    final muted = context.text.bodyLarge?.copyWith(color: context.colors.onSurfaceVariant);
    return Column(
      key: ActivityPollResultKeys.day(day),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(Fmt.dayMonth(day), style: context.text.titleMedium),
        const SizedBox(height: AppSpacing.s8),
        if (going.isEmpty && notGoing.isEmpty) Text(S.pollDayNoAnswers, style: muted),
        for (final entry in going)
          _MemberLine(
            activityId: activityId,
            entry: entry,
            icon: AppIcons.check.regular,
            role: AppIconRole.accent,
            text: S.pollMemberGoing(entry.fullName),
            style: context.text.bodyLarge,
          ),
        for (final entry in notGoing)
          _MemberLine(
            activityId: activityId,
            entry: entry,
            icon: AppIcons.close.regular,
            role: AppIconRole.secondary,
            text: S.pollMemberNotGoing(entry.fullName),
            style: muted,
          ),
      ],
    );
  }
}

class _MemberLine extends StatelessWidget {
  const _MemberLine({
    required this.activityId,
    required this.entry,
    required this.icon,
    required this.role,
    required this.text,
    required this.style,
  });

  final String activityId;
  final PollResultEntry entry;
  final IconData icon;
  final AppIconRole role;
  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
    // With large text the button goes below the name, which then keeps the whole width.
    child: StackOnLargeText(
      spacing: AppSpacing.s8,
      main: Row(
        children: [
          AppIcon(icon, role: role),
          const SizedBox(width: AppSpacing.s8),
          Expanded(child: Text(text, style: style)),
        ],
      ),
      side: _MarkButton(activityId: activityId, entry: entry),
    ),
  );
}

/// Who has not answered yet, in alphabetical order, with call and WhatsApp when the member has an Access.
// REQ-068
class _NoResponseSection extends StatelessWidget {
  const _NoResponseSection({required this.activityId, required this.result});

  final String activityId;
  final PollResult result;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(S.pollNoResponse, style: context.text.titleMedium),
      const SizedBox(height: AppSpacing.s8),
      if (result.allResponded)
        Row(
          key: ActivityPollResultKeys.allResponded,
          children: [
            AppIcon(AppIcons.check.regular, role: AppIconRole.accent),
            const SizedBox(width: AppSpacing.s8),
            Expanded(
              child: Text(S.pollAllResponded, style: context.text.bodyLarge?.copyWith(color: context.colors.primary)),
            ),
          ],
        )
      else
        for (final entry in result.withoutResponse) _NoResponseLine(activityId: activityId, entry: entry),
    ],
  );
}

class _NoResponseLine extends ConsumerWidget {
  const _NoResponseLine({required this.activityId, required this.entry});

  final String activityId;
  final PollResultEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final whatsApp = entry.whatsApp;
    return Padding(
      key: ActivityPollResultKeys.noResponse(entry.memberId),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.s8,
        runSpacing: AppSpacing.s4,
        children: [
          Text(entry.fullName, style: context.text.bodyLarge),
          // REQ-068: without an Access there is no number to call, so only the name shows
          if (whatsApp != null) ...[
            AppButton(
              key: ActivityPollResultKeys.call(entry.memberId),
              label: S.callMember,
              variant: AppButtonVariant.outline,
              size: AppButtonSize.small,
              onPressed: () => _open(context, ref, PhoneCall.uriFor(whatsApp), S.pollCallFailed),
            ),
            AppButton(
              key: ActivityPollResultKeys.whatsApp(entry.memberId),
              label: S.whatsApp,
              variant: AppButtonVariant.outline,
              size: AppButtonSize.small,
              onPressed: () => _open(context, ref, WhatsAppChat.uriFor(whatsApp), S.pollWhatsAppFailed),
            ),
          ],
          _MarkButton(activityId: activityId, entry: entry),
        ],
      ),
    );
  }

  /// Opens [url] outside the app; a plain warning when nothing could open it.
  Future<void> _open(BuildContext context, WidgetRef ref, Uri url, String failureMessage) async {
    bool opened;
    try {
      opened = await ref.read(urlOpenerProvider)(url);
    } on Exception {
      opened = false;
    }
    if (!opened && context.mounted) showProblem(context, failureMessage);
  }
}

/// Opens the sheet where the board marks the answer of the member of [entry].
// REQ-069
class _MarkButton extends ConsumerWidget {
  const _MarkButton({required this.activityId, required this.entry});

  final String activityId;
  final PollResultEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) => AppButton(
    key: ActivityPollResultKeys.mark(entry.memberId),
    label: S.markPollAnswer,
    variant: AppButtonVariant.outline,
    size: AppButtonSize.small,
    onPressed: () => _openSheet(context, ref),
  );

  Future<void> _openSheet(BuildContext context, WidgetRef ref) async {
    // Already loaded: the result on screen was built from it.
    final activity = await ref.read(activityByIdProvider(activityId).future);
    if (!context.mounted) return;
    // Not awaited: the button would keep its spinner while the sheet is open.
    unawaited(
      showAppBottomSheet<void>(
        context,
        builder: (sheetContext) => Consumer(
          builder: (sheetContext, sheetRef, _) => SingleChildScrollView(
            key: ActivityPollResultKeys.markSheet,
            padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                AppSheetHeader(title: S.markPollAnswer, subtitle: entry.fullName),
                Padding(
                  padding: const EdgeInsets.fromLTRB(AppSpacing.s24, 0, AppSpacing.s24, AppSpacing.s16),
                  // REQ-069: same form as the member's answer, opened with the saved answer; the deadline is not
                  // checked, so the board marks even after it
                  child: PollAnswerForm(
                    activity: activity,
                    initial: entry.response,
                    onSubmit: ({required choices, guestCount}) => sheetRef.read(markPollResponseProvider)(
                      activity: activity,
                      memberId: entry.memberId,
                      choices: choices,
                      guestCount: guestCount,
                    ),
                    onAnswered: () => sheetRef.invalidate(pollResultProvider(activityId)),
                    // The sheet stays until the check of the button ends.
                    onDone: () {
                      // Already closing by hand: popping again would close the page.
                      if (!(ModalRoute.of(sheetContext)?.isCurrent ?? false)) return;
                      showDone(sheetContext, S.pollAnswerMarked);
                      Navigator.pop(sheetContext);
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
