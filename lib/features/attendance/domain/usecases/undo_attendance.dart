import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_undo_error.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/member_attendance_repository.dart';

/// The member undoes their own attendance while it is pending.
class UndoAttendance {
  const UndoAttendance(this._repository);

  final MemberAttendanceRepository _repository;

  // REQ-023: the server repeats the rule
  Future<Result<AttendanceUndoError?>> call(Attendance attendance) async {
    if (!attendance.canBeUndone) return const Result.success(AttendanceUndoError.notPending);
    return _repository.undo(attendance.id);
  }
}
