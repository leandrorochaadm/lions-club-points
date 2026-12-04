import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_attendance_group.dart';
import 'package:tekton_core/tekton_core.dart' show StackOnLargeText, ThemeContext;

/// The pending attendances of one activity, approved one by one or all at once.
class PendingAttendanceGroupCard extends StatelessWidget {
  const PendingAttendanceGroupCard({
    required this.group,
    required this.enabled,
    required this.onApprove,
    required this.onApproveAll,
    this.actingKey,
    super.key,
  });

  final PendingAttendanceGroup group;
  final bool enabled;
  final ValueChanged<PendingAttendance> onApprove;
  final VoidCallback onApproveAll;

  /// Key of the button whose approval is being sent, which shows the progress.
  final Key? actingKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final approveAllKey = PendingApprovalsKeys.approveAll(group.activity.id);
    // REQ-034: the activity with its number of pending attendances, then each member and day.
    // REQ-035: the whole activity or one attendance can be approved.
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: AppTheme.space8,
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
        for (final (index, item) in group.attendances.indexed) ...[
          if (index > 0) const Divider(),
          _PendingAttendanceRow(
            item,
            key: ValueKey(item.attendance.id),
            acting: actingKey == PendingApprovalsKeys.attendanceApprove(item.attendance.id),
            onApprove: enabled ? () => onApprove(item) : null,
          ),
        ],
      ],
    );
    return Card(
      key: PendingApprovalsKeys.attendanceGroup(group.activity.id),
      margin: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding, vertical: AppTheme.space8),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        // The card shrinks smoothly when an approved attendance leaves it. AnimatedSize takes no zero duration.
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
  const _PendingAttendanceRow(this.item, {required this.acting, required this.onApprove, super.key});

  final PendingAttendance item;
  final bool acting;
  final VoidCallback? onApprove;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Stacks the button below name and day at large font sizes, so no text breaks in the middle of a word.
    return StackOnLargeText(
      main: Column(
        key: PendingApprovalsKeys.attendance(item.attendance.id),
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(item.member.fullName, style: theme.textTheme.bodyLarge),
          Text(
            Fmt.dayMonth(item.attendance.day),
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
      side: FilledButton.tonal(
        key: PendingApprovalsKeys.attendanceApprove(item.attendance.id),
        onPressed: onApprove,
        child: _ActionLabel(S.approve, acting: acting),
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
          dimension: AppTheme.space16,
          child: CircularProgressIndicator.adaptive(strokeWidth: _progressStroke),
        ),
    ],
  );
}
