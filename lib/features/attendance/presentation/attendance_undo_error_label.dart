import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_undo_error.dart';

// REQ-023
extension AttendanceUndoErrorLabel on AttendanceUndoError {
  String get label => switch (this) {
    AttendanceUndoError.notPending => S.attendanceNotPending,
  };
}
