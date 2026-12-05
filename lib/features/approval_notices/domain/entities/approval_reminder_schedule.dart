import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

/// Decides when the pending approvals reminder of a club is due. The database mirrors this rule.
// REQ-039
abstract final class ApprovalReminderSchedule {
  static const Duration quietPeriod = Duration(hours: 1);
  static const int dailyHour = 9;

  /// UTC instant of the last daily time on the club clock that is not after [now].
  // REQ-039
  static DateTime latestDailyAt({required DateTime now, required ClubTimeZone timeZone}) {
    final clock = timeZone.localDateTimeOf(now);
    final day = clock.hour >= dailyHour ? clock.day : clock.day - 1;
    return timeZone.instantOf(DateTime(clock.year, clock.month, day, dailyHour));
  }

  /// Due after the quiet period of the last pending item, and again at each daily time while items are pending.
  // REQ-039
  static bool isDue({
    required DateTime now,
    required int pendingCount,
    required DateTime? lastItemAt,
    required DateTime? lastSentAt,
    required ClubTimeZone timeZone,
  }) {
    if (pendingCount <= 0 || lastItemAt == null) return false;
    if (now.isBefore(lastItemAt.add(quietPeriod))) return false;
    if (lastSentAt == null) return true;
    final dailyAt = latestDailyAt(now: now, timeZone: timeZone);
    return lastSentAt.isBefore(dailyAt.isAfter(lastItemAt) ? dailyAt : lastItemAt);
  }
}
