import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/gamification/domain/entities/meeting_streak.dart';

const _joao = 'joao';

/// The day after the meeting of 08/19: every deadline of August is still open.
final _today = DateTime(2026, 8, 20);

/// A meeting of João's club whose type counts in the streak, as `my_streak_activities()` returns it.
/// [statuses] gives João's attendance on each day, from the first; null means no attendance on that day.
MemberActivity _meeting(
  String id,
  DateTime startDate, {
  DateTime? endDate,
  List<AttendanceStatus?> statuses = const [],
  bool canceled = false,
}) {
  final activity = Activity(
    id: id,
    clubId: '',
    activityTypeId: '',
    typeName: 'Reunião ordinária',
    name: 'Reunião de $id',
    startDate: startDate,
    endDate: endDate ?? startDate,
    points: 5,
    canceledAt: canceled ? DateTime.utc(2026, 8, 1) : null,
  );
  final days = activity.days;
  return MemberActivity(
    activity: activity,
    attendances: [
      for (var index = 0; index < statuses.length; index++)
        if (statuses[index] case final status?)
          Attendance(id: 'att-$id-$index', activityId: id, memberId: _joao, day: days[index], status: status),
    ],
  );
}

const _approved = [AttendanceStatus.approved];
const _pending = [AttendanceStatus.pending];
const _rejected = [AttendanceStatus.rejected];

/// The server order: newest first.
int _count(List<MemberActivity> activities, {DateTime? today}) =>
    MeetingStreak.from(activities: activities, today: today ?? _today).count;

void main() {
  group('MeetingStreak.from', () {
    // REQ-081: meetings of 08/05, 08/12 and 08/19 approved: "3 reuniões seguidas"
    test('should count three approved meetings in a row', () {
      final count = _count([
        _meeting('19-08', DateTime(2026, 8, 19), statuses: _approved),
        _meeting('12-08', DateTime(2026, 8, 12), statuses: _approved),
        _meeting('05-08', DateTime(2026, 8, 5), statuses: _approved),
      ]);

      expect(count, 3);
    });

    // REQ-081: 08/05 approved, 08/12 canceled, 08/19 approved: "2 reuniões seguidas"
    test('should skip a canceled meeting without breaking the streak', () {
      final count = _count([
        _meeting('19-08', DateTime(2026, 8, 19), statuses: _approved),
        _meeting('12-08', DateTime(2026, 8, 12), canceled: true),
        _meeting('05-08', DateTime(2026, 8, 5), statuses: _approved),
      ]);

      expect(count, 2);
    });

    // REQ-081: 08/05 and 08/12 approved, 08/19 pending: "2 reuniões seguidas"
    test('should skip a meeting with a pending attendance', () {
      final count = _count([
        _meeting('19-08', DateTime(2026, 8, 19), statuses: _pending),
        _meeting('12-08', DateTime(2026, 8, 12), statuses: _approved),
        _meeting('05-08', DateTime(2026, 8, 5), statuses: _approved),
      ]);

      expect(count, 2);
    });

    // REQ-081: 08/05 and 08/12 approved, 08/19 without attendance and the deadline still open: "2 reuniões seguidas"
    test('should skip a meeting without attendance while its deadline is open', () {
      final count = _count([
        _meeting('19-08', DateTime(2026, 8, 19)),
        _meeting('12-08', DateTime(2026, 8, 12), statuses: _approved),
        _meeting('05-08', DateTime(2026, 8, 5), statuses: _approved),
      ]);

      expect(count, 2);
    });

    // REQ-081: 08/05 approved, 08/12 without attendance and the deadline over, 08/19 approved: "1 reunião seguida"
    test('should stop at a meeting without attendance whose deadline is over', () {
      // On 09/12 the deadline of 08/12 (09/11) is over; the one of 08/19 (09/18) is not.
      final count = _count(today: DateTime(2026, 9, 12), [
        _meeting('19-08', DateTime(2026, 8, 19), statuses: _approved),
        _meeting('12-08', DateTime(2026, 8, 12)),
        _meeting('05-08', DateTime(2026, 8, 5), statuses: _approved),
      ]);

      expect(count, 1);
    });

    // REQ-081: 08/05 and 08/12 approved, 08/19 rejected: 0 phrases
    test('should stop at a rejected meeting', () {
      final count = _count([
        _meeting('19-08', DateTime(2026, 8, 19), statuses: _rejected),
        _meeting('12-08', DateTime(2026, 8, 12), statuses: _approved),
        _meeting('05-08', DateTime(2026, 8, 5), statuses: _approved),
      ]);

      expect(count, 0);
    });

    // REQ-081: 08/05 and 08/12 approved and Campaign of 08/15 without attendance, type without the flag:
    // "2 reuniões seguidas"
    test('should count only the meetings the server gives, leaving the unflagged campaign out', () {
      // my_streak_activities() leaves the campaign of 08/15 out: its type does not count in the streak.
      final count = _count([
        _meeting('12-08', DateTime(2026, 8, 12), statuses: _approved),
        _meeting('05-08', DateTime(2026, 8, 5), statuses: _approved),
      ]);

      expect(count, 2);
    });

    // REQ-081: meetings of 06/24 and 07/01 approved (turn of the year): "2 reuniões seguidas"
    test('should keep the streak across the turn of the Lions year', () {
      final count = _count(today: DateTime(2026, 7, 2), [
        _meeting('01-07', DateTime(2026, 7, 1), statuses: _approved),
        _meeting('24-06', DateTime(2026, 6, 24), statuses: _approved),
      ]);

      expect(count, 2);
    });

    // REQ-081: 08/05 approved and 2-day meeting on 08/12 and 08/13, with 08/12 approved and 08/13 rejected:
    // "2 reuniões seguidas"
    test('should count a meeting of several days with at least one approved day', () {
      final count = _count([
        _meeting(
          '12-08',
          DateTime(2026, 8, 12),
          endDate: DateTime(2026, 8, 13),
          statuses: [AttendanceStatus.approved, AttendanceStatus.rejected],
        ),
        _meeting('05-08', DateTime(2026, 8, 5), statuses: _approved),
      ]);

      expect(count, 2);
    });

    // REQ-081: 08/05 approved and 2-day meeting on 08/12 and 08/13, with 08/12 pending and 08/13 rejected: 0 phrases
    test('should stop at a meeting of several days with a rejected day and none approved', () {
      final count = _count([
        _meeting(
          '12-08',
          DateTime(2026, 8, 12),
          endDate: DateTime(2026, 8, 13),
          statuses: [AttendanceStatus.pending, AttendanceStatus.rejected],
        ),
        _meeting('05-08', DateTime(2026, 8, 5), statuses: _approved),
      ]);

      expect(count, 0);
    });

    // REQ-081: no meeting that counts in the streak: 0 phrases
    test('should give 0 without meetings', () {
      expect(_count(const []), 0);
    });

    // REQ-081: the streak is a value: the same meetings give equal streaks, other meetings give different ones
    test('should compare by value', () {
      final three = [
        _meeting('19-08', DateTime(2026, 8, 19), statuses: _approved),
        _meeting('12-08', DateTime(2026, 8, 12), statuses: _approved),
        _meeting('05-08', DateTime(2026, 8, 5), statuses: _approved),
      ];
      final first = MeetingStreak.from(activities: three, today: _today);
      final second = MeetingStreak.from(activities: three, today: _today);
      final other = MeetingStreak.from(activities: three.sublist(1), today: _today);

      expect(first, second);
      expect(first.hashCode, second.hashCode);
      expect(first, isNot(other));
    });
  });
}
