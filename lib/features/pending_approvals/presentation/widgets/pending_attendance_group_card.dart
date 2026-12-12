import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activity_poll/presentation/widgets/poll_answer_hint.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_attendance_group.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/decision_not_done.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppButton, AppButtonVariant, AppCard, AppSpacing, HairlineDivider, ThemeContext;

/// The pending attendances of one activity, approved or rejected one by one, or approved all at once.
class PendingAttendanceGroupCard extends StatelessWidget {
  const PendingAttendanceGroupCard({
    required this.group,
    required this.enabled,
    required this.onApprove,
    required this.onReject,
    required this.onApproveAll,
    super.key,
  });

  final PendingAttendanceGroup group;
  final bool enabled;

  /// Each decision fails with [DecisionNotDone] when it does not go through.
  final Future<void> Function(PendingAttendance item) onApprove;
  final Future<void> Function(PendingAttendance item) onReject;
  final Future<void> Function() onApproveAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // REQ-034: the activity with its number of pending attendances, then each member and day.
    // REQ-035: the whole activity or one attendance can be approved.
    // REQ-036: one attendance can be rejected.
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          overflowAlignment: OverflowBarAlignment.start,
          spacing: AppSpacing.s8,
          overflowSpacing: AppSpacing.s8,
          children: [
            Text(
              S.pendingAttendanceGroup(group.activity.name, group.count),
              key: PendingApprovalsKeys.attendanceGroupTitle(group.activity.id),
              style: theme.textTheme.titleMedium,
            ),
            AppButton(
              key: PendingApprovalsKeys.approveAll(group.activity.id),
              label: S.approveAll,
              showSuccess: true,
              onError: reportDecisionError,
              onPressed: enabled ? onApproveAll : null,
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.s8),
        for (final (index, item) in group.attendances.indexed) ...[
          if (index > 0) const HairlineDivider(),
          _PendingAttendanceRow(
            item,
            key: ValueKey(item.attendance.id),
            onApprove: enabled ? () => onApprove(item) : null,
            onReject: enabled ? () => onReject(item) : null,
          ),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s8),
      child: AppCard(
        key: PendingApprovalsKeys.attendanceGroup(group.activity.id),
        // The card shrinks smoothly when a decided attendance leaves it. AnimatedSize takes no zero duration.
        child: context.reduceMotion
            ? content
            : AnimatedSize(
                duration: context.motion.medium,
                curve: context.motion.standard,
                alignment: Alignment.topCenter,
                child: content,
              ),
      ),
    );
  }
}

class _PendingAttendanceRow extends StatelessWidget {
  const _PendingAttendanceRow(this.item, {required this.onApprove, required this.onReject, super.key});

  final PendingAttendance item;
  final Future<void> Function()? onApprove;
  final Future<void> Function()? onReject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The two buttons go below name and day: beside them they leave no room for the name on a phone.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Column(
          key: PendingApprovalsKeys.attendance(item.attendance.id),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.member.fullName, style: theme.textTheme.bodyLarge),
            Text(
              Fmt.dayMonth(item.attendance.day),
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            // REQ-085: what the member answered in the poll for this day, only as information.
            PollAnswerHintOf(
              activityId: item.activity.id,
              memberId: item.member.id,
              day: item.attendance.day,
              hintKey: PendingApprovalsKeys.pollHint(item.attendance.id),
            ),
          ],
        ),
        // The buttons wrap when they do not fit side by side.
        OverflowBar(
          alignment: MainAxisAlignment.end,
          overflowAlignment: OverflowBarAlignment.end,
          spacing: AppSpacing.s8,
          overflowSpacing: AppSpacing.s8,
          children: [
            AppButton(
              key: PendingApprovalsKeys.attendanceApprove(item.attendance.id),
              label: S.approve,
              variant: AppButtonVariant.secondary,
              showSuccess: true,
              onError: reportDecisionError,
              onPressed: onApprove,
            ),
            AppButton(
              key: PendingApprovalsKeys.attendanceReject(item.attendance.id),
              label: S.reject,
              variant: AppButtonVariant.outline,
              onError: reportDecisionError,
              onPressed: onReject,
            ),
          ],
        ),
      ],
    );
  }
}
