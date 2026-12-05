import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';

/// Who the board may mark in the activity list, and who gets a new attendance in a day.
// REQ-045
abstract final class BoardAttendanceLaunch {
  /// Whether a member with [dayAttendance] (null without any) in the day is marked with a checkbox.
  // REQ-044
  // REQ-045
  static bool keepsCheckbox(Attendance? dayAttendance) =>
      dayAttendance == null || dayAttendance.status == AttendanceStatus.approved;

  /// The members that "mark all" marks, given the attendances of the day.
  // REQ-045
  static Set<String> markAllIds({
    required Iterable<String> memberIds,
    required Iterable<Attendance> dayAttendances,
  }) {
    final byMember = {for (final attendance in dayAttendances) attendance.memberId: attendance};
    return {
      for (final memberId in memberIds)
        if (keepsCheckbox(byMember[memberId])) memberId,
    };
  }

  /// The present members that get a new attendance: those with none in the day, whatever its status.
  // REQ-045
  static Set<String> newAttendanceIds({
    required Set<String> presentMemberIds,
    required Set<String> withAttendanceIds,
  }) => presentMemberIds.difference(withAttendanceIds);
}
