import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/member_attendance_repository.dart';

/// The member marks their own attendance, pending until the board approves it.
class MarkAttendance {
  const MarkAttendance(this._repository);

  final MemberAttendanceRepository _repository;

  /// [today] is the day on the club clock.
  // REQ-022: the pending status is saved by the server
  Future<Result<AttendanceMarkError?>> call({
    required MemberActivity activity,
    required DateTime day,
    required DateTime today,
  }) async {
    // REQ-019
    if (!activity.activity.isSelfCheckInOpenOn(day, today)) {
      return const Result.success(AttendanceMarkError.notOpenYet);
    }
    // REQ-020
    if (activity.activity.isSelfCheckInDeadlinePassedOn(today)) {
      return const Result.success(AttendanceMarkError.deadlinePassed);
    }
    return _repository.mark(activityId: activity.activity.id, day: DateTime(day.year, day.month, day.day));
  }
}
