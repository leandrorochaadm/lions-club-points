import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

/// How long a pending attendance of the member waits for the approval of the board.
// REQ-086
abstract final class PendingWait {
  /// From this many days of wait on, the member sees the notice and may talk to the board.
  // REQ-086
  static const int minWaitDaysForNotice = 3;

  /// Calendar days, on the club clock, from the day [attendance] was marked until the day of [now]; null when the
  /// attendance is not pending or does not carry the instant it was marked.
  // REQ-086, REQ-073
  static int? daysWaiting({required Attendance attendance, required DateTime now, required ClubTimeZone timeZone}) {
    final createdAt = attendance.createdAt;
    if (attendance.status != AttendanceStatus.pending || createdAt == null) return null;
    final days = _utcDay(timeZone.localDateOf(now)).difference(_utcDay(timeZone.localDateOf(createdAt))).inDays;
    // A marking ahead of the device clock counts as today.
    return days < 0 ? 0 : days;
  }

  /// Whether the member sees "Sua presença espera a aprovação há N dias" next to [attendance].
  // REQ-086
  static bool showsNotice({required Attendance attendance, required DateTime now, required ClubTimeZone timeZone}) {
    final days = daysWaiting(attendance: attendance, now: now, timeZone: timeZone);
    return days != null && days >= minWaitDaysForNotice;
  }

  /// UTC midnight of [date], so the difference in days ignores the daylight saving time of the device.
  static DateTime _utcDay(DateTime date) => DateTime.utc(date.year, date.month, date.day);
}
