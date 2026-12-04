import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/member_attendance_repository.dart';

/// The member marks their own attendance, pending until the board approves it.
class MarkAttendance {
  const MarkAttendance(this._repository);

  final MemberAttendanceRepository _repository;

  // REQ-022: the pending status is saved by the server
  Future<Result<AttendanceMarkError?>> call({required MemberActivity activity, required DateTime day}) =>
      _repository.mark(activityId: activity.activity.id, day: DateTime(day.year, day.month, day.day));
}
