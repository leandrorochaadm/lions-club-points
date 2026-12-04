import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_attendance_group.dart';
import 'package:tekton_core/tekton_core.dart' show StackOnLargeText;

/// The pending attendances of one activity, without actions.
class PendingAttendanceGroupCard extends StatelessWidget {
  const PendingAttendanceGroupCard({required this.group, super.key});

  final PendingAttendanceGroup group;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // REQ-034: the activity with its number of pending attendances, then each member and day.
    return Card(
      key: PendingApprovalsKeys.attendanceGroup(group.activity.id),
      margin: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding, vertical: AppTheme.space8),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppTheme.space8,
          children: [
            Text(
              S.pendingAttendanceGroup(group.activity.name, group.count),
              key: PendingApprovalsKeys.attendanceGroupTitle(group.activity.id),
              style: theme.textTheme.titleMedium,
            ),
            for (final (index, item) in group.attendances.indexed) ...[
              if (index > 0) const Divider(),
              _PendingAttendanceRow(item),
            ],
          ],
        ),
      ),
    );
  }
}

class _PendingAttendanceRow extends StatelessWidget {
  const _PendingAttendanceRow(this.item);

  final PendingAttendance item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Stacks name and day at large font sizes, so neither breaks in the middle of a word.
    return StackOnLargeText(
      key: PendingApprovalsKeys.attendance(item.attendance.id),
      main: Text(item.member.fullName, style: theme.textTheme.bodyLarge),
      side: Text(
        Fmt.dayMonth(item.attendance.day),
        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
      ),
    );
  }
}
