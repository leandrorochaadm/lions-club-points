import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';

// REQ-022
extension AttendanceStatusLabel on AttendanceStatus {
  String get label => switch (this) {
    AttendanceStatus.pending => S.attendancePending,
    AttendanceStatus.approved => S.attendanceApproved,
    AttendanceStatus.rejected => S.attendanceRejected,
    AttendanceStatus.canceled => S.attendanceCanceled,
  };
}
