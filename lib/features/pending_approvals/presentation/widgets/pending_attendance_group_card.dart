import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activity_poll/presentation/widgets/poll_answer_hint.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_attendance_group.dart';
import 'package:tekton_core/tekton_core.dart' show ThemeContext;

/// The pending attendances of one activity, approved or rejected one by one, or approved all at once.
class PendingAttendanceGroupCard extends StatelessWidget {
  const PendingAttendanceGroupCard({
    required this.group,
    required this.enabled,
    required this.onApprove,
    required this.onReject,
    required this.onApproveAll,
    this.actingKey,
    super.key,
  });

  final PendingAttendanceGroup group;
  final bool enabled;
  final ValueChanged<PendingAttendance> onApprove;
  final ValueChanged<PendingAttendance> onReject;
  final VoidCallback onApproveAll;

  /// Key of the button whose decision is being sent, which shows the progress.
  final Key? actingKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final approveAllKey = PendingApprovalsKeys.approveAll(group.activity.id);
    // REQ-034: the activity with its number of pending attendances, then each member and day.
    // REQ-035: the whole activity or one attendance can be approved.
    // REQ-036: one attendance can be rejected.
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OverflowBar(
          alignment: MainAxisAlignment.spaceBetween,
          overflowAlignment: OverflowBarAlignment.start,
          spacing: AppTheme.space8,
          overflowSpacing: AppTheme.space8,
          children: [
            Text(
              S.pendingAttendanceGroup(group.activity.name, group.count),
              key: PendingApprovalsKeys.attendanceGroupTitle(group.activity.id),
              style: theme.textTheme.titleMedium,
            ),
            FilledButton(
              key: approveAllKey,
              onPressed: enabled ? onApproveAll : null,
              child: _ActionLabel(S.approveAll, acting: actingKey == approveAllKey),
            ),
          ],
        ),
        const SizedBox(height: AppTheme.space8),
        for (final (index, item) in group.attendances.indexed) ...[
          if (index > 0) const Divider(height: AppTheme.space4),
          _PendingAttendanceRow(
            item,
            key: ValueKey(item.attendance.id),
            actingApprove: actingKey == PendingApprovalsKeys.attendanceApprove(item.attendance.id),
            actingReject: actingKey == PendingApprovalsKeys.attendanceReject(item.attendance.id),
            onApprove: enabled ? () => onApprove(item) : null,
            onReject: enabled ? () => onReject(item) : null,
          ),
        ],
      ],
    );
    return Card(
      key: PendingApprovalsKeys.attendanceGroup(group.activity.id),
      margin: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding, vertical: AppTheme.space8),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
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
  const _PendingAttendanceRow(
    this.item, {
    required this.actingApprove,
    required this.actingReject,
    required this.onApprove,
    required this.onReject,
    super.key,
  });

  /// Material's default button height.
  static const double _buttonHeight = 40;

  final PendingAttendance item;
  final bool actingApprove;
  final bool actingReject;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // The two buttons go below name and day: beside them they leave no room for the name on a phone.
    // Narrower than the default padding, so both buttons fit side by side on a 360 px phone.
    const buttonPadding = EdgeInsets.symmetric(horizontal: AppTheme.space12);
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
          spacing: AppTheme.space8,
          overflowSpacing: AppTheme.space8,
          children: [
            FilledButton.tonal(
              key: PendingApprovalsKeys.attendanceApprove(item.attendance.id),
              onPressed: onApprove,
              style: FilledButton.styleFrom(padding: buttonPadding),
              child: _ActionLabel(S.approve, acting: actingApprove),
            ),
            OutlinedButton(
              key: PendingApprovalsKeys.attendanceReject(item.attendance.id),
              onPressed: onReject,
              // The theme asks outlined buttons for the full width, which an OverflowBar does not limit. The height
              // matches the filled button beside it; the touch target stays at 48.
              style: OutlinedButton.styleFrom(
                padding: buttonPadding,
                minimumSize: const Size(AppTheme.minTouchTarget, _buttonHeight),
              ),
              child: _ActionLabel(S.reject, acting: actingReject),
            ),
          ],
        ),
      ],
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
          dimension: AppTheme.space16,
          child: CircularProgressIndicator.adaptive(strokeWidth: _progressStroke),
        ),
    ],
  );
}
