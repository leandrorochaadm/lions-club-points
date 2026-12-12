import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_status_label.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/attendance_status_badge.dart';
import 'package:tekton_core/tekton_core.dart' show AppListTile, ThemeContext;

/// One attendance of "my attendances": activity name, day, status and points.
// REQ-029
class MyAttendanceTile extends StatelessWidget {
  const MyAttendanceTile({super.key, required this.attendance});

  final Attendance attendance;

  @override
  Widget build(BuildContext context) {
    final name = attendance.activityName ?? '';
    final day = Fmt.dayMonth(attendance.day);
    final points = attendance.points;
    final pointsText = points == null ? null : S.pointsLabel(points);
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        AttendanceStatusBadge(status: attendance.status),
        if (pointsText != null)
          Text(
            pointsText,
            key: MyAttendancesKeys.points(attendance.id),
            style: Theme.of(context).tabularNumber.copyWith(color: _pointsColor(context)),
          ),
      ],
    );
    // A screen reader hears the whole item as one sentence instead of its loose pieces.
    // `AppListTile` grows with its trailing, so the badge and the points fit at any font size.
    return Semantics(
      container: true,
      label: [name, day, attendance.status.label, ?pointsText].join(' — '),
      excludeSemantics: true,
      child: AppListTile(
        key: MyAttendancesKeys.item(attendance.id),
        title: name,
        subtitle: day,
        trailing: details,
      ),
    );
  }

  // REQ-029: only points that count are shown in the normal color; the others are grayed out
  Color _pointsColor(BuildContext context) =>
      attendance.status.countsPoints ? context.colors.onSurface : context.colors.onSurfaceVariant;
}
