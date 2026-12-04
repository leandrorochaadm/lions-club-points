import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';

extension AttendanceApprovalErrorLabel on AttendanceApprovalError {
  String get label => switch (this) {
    AttendanceApprovalError.notPending => S.attendanceAlreadyDecided,
  };
}
