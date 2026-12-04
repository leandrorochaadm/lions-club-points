import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';

// REQ-022
extension AttendanceMarkErrorLabel on AttendanceMarkError {
  String get label => switch (this) {
    AttendanceMarkError.activityNotFound => S.attendanceActivityNotFound,
    AttendanceMarkError.notOpenYet => S.attendanceNotOpenYet,
    AttendanceMarkError.deadlinePassed => S.attendanceDeadlinePassed,
    AttendanceMarkError.notActivityDay => S.attendanceNotActivityDay,
    AttendanceMarkError.alreadyMarked => S.attendanceAlreadyMarked,
    AttendanceMarkError.rejected => S.attendanceRejectedNotice,
  };
}
