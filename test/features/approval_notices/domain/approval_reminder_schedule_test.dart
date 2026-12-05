import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/approval_reminder_schedule.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

/// Instant at which a São Paulo clock (UTC-3) shows the given time of August 2026.
DateTime _saoPaulo(int day, int hour, [int minute = 0]) => DateTime.utc(2026, 8, day, hour + 3, minute);

bool _isDue({
  required DateTime now,
  required DateTime? lastItemAt,
  DateTime? lastSentAt,
  int pendingCount = 5,
  ClubTimeZone timeZone = ClubTimeZone.saoPaulo,
}) => ApprovalReminderSchedule.isDue(
  now: now,
  pendingCount: pendingCount,
  lastItemAt: lastItemAt,
  lastSentAt: lastSentAt,
  timeZone: timeZone,
);

DateTime _latestDailyAt(DateTime now) =>
    ApprovalReminderSchedule.latestDailyAt(now: now, timeZone: ClubTimeZone.saoPaulo);

void main() {
  group('ApprovalReminderSchedule.isDue', () {
    // REQ-039: last attendance marked at 21h30, nothing new after it: 1 reminder at 22h30, not 25 reminders
    test('should be due one hour after the last pending item', () {
      expect(_isDue(now: _saoPaulo(5, 22, 30), pendingCount: 25, lastItemAt: _saoPaulo(5, 21, 30)), isTrue);
    });

    // REQ-039: last attendance at 21h30, at 22h29 no reminder yet: 0 reminders
    test('should not be due before the quiet period ends', () {
      expect(_isDue(now: _saoPaulo(5, 22, 29), pendingCount: 25, lastItemAt: _saoPaulo(5, 21, 30)), isFalse);
    });

    // REQ-039: the reminder goes out exactly 1 hour after the last item
    test('should be due exactly at the end of the quiet period', () {
      final lastItemAt = _saoPaulo(5, 21, 30);

      expect(_isDue(now: lastItemAt.add(const Duration(hours: 1)), lastItemAt: lastItemAt), isTrue);
    });

    // REQ-039: on the same night, 2 membership requests and 25 attendances, the last at 21h30: 1 reminder at 22h30
    test('should be due once for attendances and requests together', () {
      expect(_isDue(now: _saoPaulo(5, 22, 30), pendingCount: 27, lastItemAt: _saoPaulo(5, 21, 30)), isTrue);
    });

    // REQ-039: attendance at 21h30 and another at 22h00: 1 reminder at 23h00
    test('should postpone the reminder when a new item arrives', () {
      final lastItemAt = _saoPaulo(5, 22);

      expect(_isDue(now: _saoPaulo(5, 22, 30), lastItemAt: lastItemAt), isFalse);
      expect(_isDue(now: _saoPaulo(5, 22, 59), lastItemAt: lastItemAt), isFalse);
      expect(_isDue(now: _saoPaulo(5, 23), lastItemAt: lastItemAt), isTrue);
    });

    // REQ-039: reminder sent at 22h30 and 5 items still pending: no repetition before 9h00 of the next day
    test('should not repeat before the next daily time', () {
      final lastItemAt = _saoPaulo(5, 21, 30);
      final lastSentAt = _saoPaulo(5, 22, 30);

      expect(_isDue(now: _saoPaulo(5, 23, 30), lastItemAt: lastItemAt, lastSentAt: lastSentAt), isFalse);
      expect(_isDue(now: _saoPaulo(6, 8, 59), lastItemAt: lastItemAt, lastSentAt: lastSentAt), isFalse);
    });

    // REQ-039: the board approves 20 of 25 on the night: reminder at 9h00 of the next day
    test('should repeat at nine on the club clock while items are pending', () {
      expect(
        _isDue(now: _saoPaulo(6, 9), lastItemAt: _saoPaulo(5, 21, 30), lastSentAt: _saoPaulo(5, 22, 30)),
        isTrue,
      );
    });

    // REQ-039: the reminder is repeated at 9h00 every day until nothing is left
    test('should repeat once a day', () {
      final lastItemAt = _saoPaulo(5, 21, 30);
      final lastSentAt = _saoPaulo(6, 9);

      expect(_isDue(now: _saoPaulo(6, 9, 1), lastItemAt: lastItemAt, lastSentAt: lastSentAt), isFalse);
      expect(_isDue(now: _saoPaulo(7, 9), lastItemAt: lastItemAt, lastSentAt: lastSentAt), isTrue);
    });

    // REQ-039: the board approves all 25 before the next morning: 0 reminders at 9h00
    test('should not be due without pending items', () {
      expect(
        _isDue(
          now: _saoPaulo(6, 9),
          pendingCount: 0,
          lastItemAt: _saoPaulo(5, 21, 30),
          lastSentAt: _saoPaulo(5, 22, 30),
        ),
        isFalse,
      );
    });

    // REQ-039: without pending items the system sends no reminder
    test('should not be due when there is no pending item', () {
      expect(_isDue(now: _saoPaulo(6, 9), pendingCount: 0, lastItemAt: null), isFalse);
    });

    // REQ-039: club in Ji-Paraná: daily reminder at 9h00 of Rondônia, 10h00 in Brasília
    test('should use the club time zone for the daily time', () {
      final lastItemAt = DateTime.utc(2026, 8, 5, 12);
      final lastSentAt = DateTime.utc(2026, 8, 5, 13);

      expect(
        _isDue(
          now: DateTime.utc(2026, 8, 6, 12, 59),
          lastItemAt: lastItemAt,
          lastSentAt: lastSentAt,
          timeZone: ClubTimeZone.portoVelho,
        ),
        isFalse,
      );
      expect(
        _isDue(
          now: DateTime.utc(2026, 8, 6, 13),
          lastItemAt: lastItemAt,
          lastSentAt: lastSentAt,
          timeZone: ClubTimeZone.portoVelho,
        ),
        isTrue,
      );
    });

    // REQ-039: an attendance at 8h30 postpones the 9h00 reminder to 9h30
    test('should postpone the daily reminder after a recent item', () {
      final lastItemAt = _saoPaulo(6, 8, 30);
      final lastSentAt = _saoPaulo(5, 9);

      expect(_isDue(now: _saoPaulo(6, 9), lastItemAt: lastItemAt, lastSentAt: lastSentAt), isFalse);
      expect(_isDue(now: _saoPaulo(6, 9, 30), lastItemAt: lastItemAt, lastSentAt: lastSentAt), isTrue);
    });

    // REQ-039: the last reminder already covered every item and 9h00 has not come again: no reminder
    test('should not be due when the last reminder already covered every item', () {
      expect(
        _isDue(now: _saoPaulo(5, 22, 40), lastItemAt: _saoPaulo(5, 21, 30), lastSentAt: _saoPaulo(5, 22, 30)),
        isFalse,
      );
    });
  });

  group('ApprovalReminderSchedule.latestDailyAt', () {
    // REQ-039: the daily time is 9h00 on the club clock, also across the turn of the month
    test("should return the last nine o'clock on the club clock", () {
      expect(_latestDailyAt(_saoPaulo(6, 8, 59)), _saoPaulo(5, 9));
      expect(_latestDailyAt(_saoPaulo(6, 9)), _saoPaulo(6, 9));
      expect(_latestDailyAt(DateTime.utc(2026, 9, 1, 11)), DateTime.utc(2026, 8, 31, 12));
    });
  });
}
