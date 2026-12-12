import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/widgets/poll_answer_hint.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/board_attendance_launch.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_approval_error_label.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/attendance_status_badge.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppSizes, AppSpacing, ThemeContext;

/// The participants section of the activity form: counter, mark/unmark all and the list of members.
///
/// A member whose attendance is not approved shows its status instead of the checkbox, and is decided right there.
class ActivityParticipants extends ConsumerStatefulWidget {
  const ActivityParticipants({
    required this.members,
    required this.marked,
    required this.onToggle,
    required this.onMarkAll,
    required this.onUnmarkAll,
    required this.onApproved,
    this.activityId,
    this.enabled = true,
    super.key,
  });

  final List<Member> members;
  final Set<String> marked;
  final ValueChanged<String> onToggle;

  /// Receives the ids of the members that "mark all" marks.
  final ValueChanged<Set<String>> onMarkAll;
  final VoidCallback onUnmarkAll;

  /// Receives the id of the member whose attendance was just approved.
  final ValueChanged<String> onApproved;

  /// Null for a new activity, which has no attendance yet.
  final String? activityId;

  /// False while the form is being saved.
  final bool enabled;

  @override
  ConsumerState<ActivityParticipants> createState() => _ActivityParticipantsState();
}

class _ActivityParticipantsState extends ConsumerState<ActivityParticipants> {
  // Locks every decision, so that two never run at once.
  bool _busy = false;
  Key? _actingKey;

  // REQ-044: the board approves or rejects an attendance in the activity list
  // REQ-046: approving also fixes a rejection made by mistake
  Future<void> _decide(Key actingKey, Attendance attendance, {required bool approve}) async {
    if (_busy || !widget.enabled) return;
    unawaited(HapticFeedback.lightImpact());
    setState(() {
      _busy = true;
      _actingKey = actingKey;
    });
    try {
      final result = approve
          ? await ref.read(approveAttendanceProvider)(attendance)
          : await ref.read(rejectAttendanceProvider)(attendance);
      if (!mounted) return;

      switch (result) {
        case Success(value: null):
          if (approve) widget.onApproved(attendance.memberId);
          ref.invalidate(activityAttendancesProvider(attendance.activityId));
          ref.invalidate(clubRankingProvider);
          ref.invalidate(pendingApprovalsProvider);
          ref.invalidate(activityParticipantsProvider);
        case Success(value: final error?):
          showProblem(context, error.label);
          ref.invalidate(activityAttendancesProvider(attendance.activityId));
        case Failed(:final failure):
          showProblem(context, failure.message);
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _actingKey = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final members = widget.members;
    final activityId = widget.activityId;
    // While loading or after a failure the list keeps the checkboxes: saving never touches a non-approved attendance.
    final attendances = activityId == null
        ? const <Attendance>[]
        : ref.watch(activityAttendancesProvider(activityId)).value ?? const <Attendance>[];
    final byMember = {for (final attendance in attendances) attendance.memberId: attendance};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(S.participants, style: theme.sectionLabel),
        const SizedBox(height: AppSpacing.s8),
        // A club without members (its first day): saving stays enabled, because registering the activity with nobody
        // marked is a two-step flow the club already uses.
        if (members.isEmpty)
          Text(S.noMembersToMark, style: theme.textTheme.bodyMedium)
        else ...[
          Text(
            S.participantsCounter(widget.marked.length, members.length),
            key: ActivityFormKeys.participantsCounter,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppSpacing.s8),
          // `Expanded` on both: the theme asks buttons for the full width, which overflows a bare `Row`.
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: ActivityFormKeys.markAllButton,
                  // REQ-045
                  onPressed: () => widget.onMarkAll(
                    BoardAttendanceLaunch.markAllIds(
                      memberIds: members.map((member) => member.id),
                      dayAttendances: attendances,
                    ),
                  ),
                  child: const Text(S.markAll),
                ),
              ),
              const SizedBox(width: AppSpacing.s8),
              Expanded(
                child: OutlinedButton(
                  key: ActivityFormKeys.unmarkAllButton,
                  onPressed: widget.onUnmarkAll,
                  child: const Text(S.unmarkAll),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          // `Column`, not `ListView`: the whole screen scrolls.
          Column(
            key: ActivityFormKeys.participantsList,
            children: [for (final member in members) _row(context, member, byMember[member.id])],
          ),
        ],
      ],
    );
  }

  Widget _row(BuildContext context, Member member, Attendance? attendance) {
    final Widget content;
    // REQ-044: only a member without attendance, or with an approved one, keeps the checkbox
    if (attendance == null || BoardAttendanceLaunch.keepsCheckbox(attendance)) {
      content = CheckboxListTile(
        key: ActivityFormKeys.participantTile(member.id),
        value: widget.marked.contains(member.id),
        onChanged: (_) => widget.onToggle(member.id),
        title: Text(member.fullName),
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
      );
    } else {
      final approveKey = ActivityFormKeys.participantApprove(attendance.id);
      final rejectKey = ActivityFormKeys.participantReject(attendance.id);
      final canDecide = widget.enabled && !_busy;
      content = _DecisionRow(
        key: ActivityFormKeys.participantDecision(member.id),
        member: member,
        attendance: attendance,
        actingApprove: _actingKey == approveKey,
        actingReject: _actingKey == rejectKey,
        onApprove: canDecide ? () => _decide(approveKey, attendance, approve: true) : null,
        onReject: canDecide ? () => _decide(rejectKey, attendance, approve: false) : null,
      );
    }
    // The row fades when the member's attendance changes status.
    return AnimatedSwitcher(
      key: ValueKey(member.id),
      duration: context.duration((motion) => motion.medium),
      layoutBuilder: (current, previous) =>
          Stack(alignment: Alignment.topCenter, fit: StackFit.passthrough, children: [...previous, ?current]),
      child: KeyedSubtree(key: ValueKey(attendance?.status), child: content),
    );
  }
}

/// Name and status of a member whose attendance is not approved, with the decisions its status allows.
class _DecisionRow extends StatelessWidget {
  const _DecisionRow({
    required this.member,
    required this.attendance,
    required this.actingApprove,
    required this.actingReject,
    required this.onApprove,
    required this.onReject,
    super.key,
  });

  /// Material's default button height.
  static const double _buttonHeight = 40;

  final Member member;
  final Attendance attendance;
  final bool actingApprove;
  final bool actingReject;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    final status = attendance.status;
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppSpacing.s12);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The badge goes below the name when they do not fit side by side.
          Wrap(
            spacing: AppSpacing.s8,
            runSpacing: AppSpacing.s4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(member.fullName, style: Theme.of(context).textTheme.bodyLarge),
              AttendanceStatusBadge(key: ActivityFormKeys.participantStatus(member.id), status: status),
              // REQ-085: what the member answered in the poll for the day of the attendance, only as information.
              PollAnswerHintOf(
                activityId: attendance.activityId,
                memberId: member.id,
                day: attendance.day,
                hintKey: ActivityFormKeys.participantPollHint(attendance.id),
              ),
            ],
          ),
          if (status.canBeApproved || status.canBeRejected)
            OverflowBar(
              alignment: MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              spacing: AppSpacing.s8,
              overflowSpacing: AppSpacing.s8,
              children: [
                // REQ-046
                if (status.canBeApproved)
                  FilledButton.tonal(
                    key: ActivityFormKeys.participantApprove(attendance.id),
                    onPressed: onApprove,
                    style: FilledButton.styleFrom(
                      padding: buttonPadding,
                    ),
                    child: _ActionLabel(S.approve, acting: actingApprove),
                  ),
                if (status.canBeRejected)
                  OutlinedButton(
                    key: ActivityFormKeys.participantReject(attendance.id),
                    onPressed: onReject,
                    // The theme asks outlined buttons for the full width, which an OverflowBar does not limit.
                    style: OutlinedButton.styleFrom(
                      padding: buttonPadding,
                      minimumSize: const Size(AppSizes.touchTarget, _buttonHeight),
                    ),
                    child: _ActionLabel(S.reject, acting: actingReject),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

/// A button label that fades into a progress indicator, without changing the size of the button.
class _ActionLabel extends StatelessWidget {
  const _ActionLabel(this.text, {required this.acting});

  static const double _progressStroke = 2;

  final String text;
  final bool acting;

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.center,
    children: [
      AnimatedOpacity(
        opacity: acting ? 0 : 1,
        duration: context.duration((motion) => motion.fast),
        alwaysIncludeSemantics: true,
        child: Text(text, textAlign: TextAlign.center),
      ),
      if (acting)
        const SizedBox.square(
          dimension: AppSpacing.s16,
          child: CircularProgressIndicator.adaptive(strokeWidth: _progressStroke),
        ),
    ],
  );
}
