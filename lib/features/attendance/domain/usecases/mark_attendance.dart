import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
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
    final markedDay = DateTime(day.year, day.month, day.day);
    // REQ-021
    if (!activity.activity.days.contains(markedDay)) {
      return const Result.success(AttendanceMarkError.notActivityDay);
    }
    // REQ-019
    // REQ-021: each day opens on its own date
    if (!activity.activity.isSelfCheckInOpenOn(markedDay, today)) {
      return const Result.success(AttendanceMarkError.notOpenYet);
    }
    // REQ-020
    // REQ-021: all days close together, counted from the end date
    if (activity.activity.isSelfCheckInDeadlinePassedOn(today)) {
      return const Result.success(AttendanceMarkError.deadlinePassed);
    }
    final attendance = activity.attendanceOn(markedDay);
    // REQ-025: a rejected day stays rejected, the other days are not affected
    if (attendance?.status == AttendanceStatus.rejected) {
      return const Result.success(AttendanceMarkError.rejected);
    }
    // REQ-024
    if (attendance != null) {
      return const Result.success(AttendanceMarkError.alreadyMarked);
    }
    return _repository.mark(activityId: activity.activity.id, day: markedDay);
  }
}
