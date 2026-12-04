import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_status_label.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/attendance_status_badge.dart';
import 'package:tekton_core/tekton_core.dart' show ThemeContext;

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
    // The two lines on the right only fit the tile height at the default font size; larger fonts stack them below.
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1;
    final dayText = Text(day, key: MyAttendancesKeys.date(attendance.id));
    final details = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: stacked ? CrossAxisAlignment.start : CrossAxisAlignment.end,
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
    return Semantics(
      container: true,
      label: [name, day, attendance.status.label, ?pointsText].join(' — '),
      excludeSemantics: true,
      child: ListTile(
        key: MyAttendancesKeys.item(attendance.id),
        title: Text(name),
        subtitle: stacked
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [dayText, details])
            : dayText,
        trailing: stacked ? null : details,
      ),
    );
  }

  // REQ-029: only points that count are shown in the normal color; the others are grayed out
  Color _pointsColor(BuildContext context) =>
      attendance.status.countsPoints ? context.colors.onSurface : context.colors.onSurfaceVariant;
}
