import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';

/// Attendances as handled by the board.
abstract interface class AttendanceApprovalRepository {
  // REQ-034
  Future<Result<List<PendingAttendance>>> pending();

  /// The attendances of the activity on its start day, in every status.
  // REQ-044
  Future<Result<List<Attendance>>> ofActivity(String activityId);

  /// A null value means the attendance was approved.
  // REQ-035
  Future<Result<AttendanceApprovalError?>> approve(String attendanceId);

  // REQ-035
  Future<Result<void>> approveAllOf(String activityId);

  /// A null value means the attendance was rejected.
  // REQ-036
  Future<Result<AttendanceApprovalError?>> reject(String attendanceId);
}
