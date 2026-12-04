import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';

/// Attendance managed by the member themselves.
abstract interface class MemberAttendanceRepository {
  /// A null value means the attendance was saved.
  // REQ-022
  Future<Result<AttendanceMarkError?>> mark({required String activityId, required DateTime day});
}
