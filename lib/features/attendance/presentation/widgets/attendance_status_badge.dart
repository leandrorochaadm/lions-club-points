import 'package:flutter/material.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_status_label.dart';
import 'package:tekton_core/tekton_core.dart' show AppIcons, AppStatusPill, AppTone;

/// Attendance status as a pill of the matching tone; a pending one pulses, and a change of status pops without
/// vibrating.
class AttendanceStatusBadge extends StatelessWidget {
  const AttendanceStatusBadge({super.key, required this.status});

  final AttendanceStatus status;

  @override
  Widget build(BuildContext context) {
    // REQ-026
    final (tone, icon) = switch (status) {
      AttendanceStatus.pending => (AppTone.warning, null),
      AttendanceStatus.approved => (AppTone.success, AppIcons.check.regular),
      AttendanceStatus.rejected => (AppTone.danger, AppIcons.close.regular),
      AttendanceStatus.canceled => (AppTone.neutral, AppIcons.cancelled.regular),
    };
    return AppStatusPill(label: status.label, tone: tone, icon: icon, live: status == AttendanceStatus.pending);
  }
}
