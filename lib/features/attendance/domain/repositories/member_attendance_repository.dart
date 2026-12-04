import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_undo_error.dart';

/// Attendance managed by the member themselves.
abstract interface class MemberAttendanceRepository {
  /// A null value means the attendance was saved.
  // REQ-022
  Future<Result<AttendanceMarkError?>> mark({required String activityId, required DateTime day});

  /// Deletes a pending attendance. A null value means it was deleted.
  // REQ-023
  Future<Result<AttendanceUndoError?>> undo(String attendanceId);

  /// The member's own attendances, from the newest to the oldest, as sorted by the server.
  /// A null [status] means every status.
  // REQ-027
  // REQ-028
  Future<Result<List<Attendance>>> listMine({required int limit, required int offset, AttendanceStatus? status});
}
