import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/member_poll_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

void main() {
  Activity activity({String id = 'act-1'}) => Activity(
    id: id,
    clubId: '',
    activityTypeId: '',
    typeName: 'Reunião',
    name: 'Reunião de 5 de agosto',
    startDate: DateTime(2026, 8, 5),
    endDate: DateTime(2026, 8, 5),
    points: 10,
  );

  ActivityPoll poll({String id = 'poll-1', DateTime? deadline}) =>
      ActivityPoll(id: id, activityId: 'act-1', deadline: deadline ?? DateTime.utc(2026, 12, 19, 21));

  group('MemberActivity', () {
    test('should be equal when the activity is equal', () {
      final first = MemberActivity(activity: activity());
      final second = MemberActivity(activity: activity());

      expect(first, second);
      expect(first.hashCode, second.hashCode);
    });

    test('should differ when the activity changes', () {
      expect(MemberActivity(activity: activity()), isNot(MemberActivity(activity: activity(id: 'act-2'))));
    });

    test('should have no attendances by default', () {
      expect(MemberActivity(activity: activity()).attendances, isEmpty);
    });

    test('should differ when the attendances change', () {
      MemberActivity withStatus(AttendanceStatus status) => MemberActivity(
        activity: activity(),
        attendances: [
          Attendance(id: 'att-1', activityId: 'act-1', memberId: 'mem-1', day: DateTime(2026, 8, 5), status: status),
        ],
      );

      expect(withStatus(AttendanceStatus.pending), withStatus(AttendanceStatus.pending));
      expect(withStatus(AttendanceStatus.pending).hashCode, withStatus(AttendanceStatus.pending).hashCode);
      expect(withStatus(AttendanceStatus.pending), isNot(MemberActivity(activity: activity())));
      expect(withStatus(AttendanceStatus.pending), isNot(withStatus(AttendanceStatus.approved)));
    });

    // REQ-052: a regular meeting without a poll has no poll in the member's list
    test('should have no poll by default', () {
      final item = MemberActivity(activity: activity());

      expect(item.poll, isNull);
      expect(item.hasPoll, isFalse);
    });

    // REQ-052: the dinner of 12/20 with a poll and deadline 12/19 at 18:00 carries its poll in the member's list
    test('should have a poll when one is given', () {
      MemberActivity withPoll() => MemberActivity(activity: activity(), poll: poll());

      expect(withPoll().hasPoll, isTrue);
      expect(withPoll().poll, poll());
      expect(withPoll(), withPoll());
      expect(withPoll().hashCode, withPoll().hashCode);
    });

    // REQ-052: items that differ only by the poll are different
    test('should differ when the poll changes', () {
      final item = MemberActivity(activity: activity(), poll: poll());

      expect(item, isNot(MemberActivity(activity: activity())));
      expect(
        item,
        isNot(
          MemberActivity(
            activity: activity(),
            poll: poll(id: 'poll-2'),
          ),
        ),
      );
      expect(
        item,
        isNot(
          MemberActivity(
            activity: activity(),
            poll: poll(deadline: DateTime.utc(2026, 12, 19, 22)),
          ),
        ),
      );
    });

    // REQ-090: without information the member has not answered the poll
    test('should not have the poll answered by default', () {
      expect(MemberActivity(activity: activity(), poll: poll()).pollAnswered, isFalse);
    });

    // REQ-090: items that differ only by the member's answer are different
    test('should differ when pollAnswered changes', () {
      MemberActivity answered() => MemberActivity(activity: activity(), poll: poll(), pollAnswered: true);

      expect(answered(), answered());
      expect(answered().hashCode, answered().hashCode);
      expect(answered(), isNot(MemberActivity(activity: activity(), poll: poll())));
    });

    // REQ-022: the attendance of 05/08 is found even when the time of day differs
    test('should find the attendance of the day ignoring the time', () {
      final attendance = Attendance(
        id: 'att-1',
        activityId: 'act-1',
        memberId: 'mem-1',
        day: DateTime(2026, 8, 5, 8, 30),
        status: AttendanceStatus.pending,
      );
      final item = MemberActivity(activity: activity(), attendances: [attendance]);

      expect(item.attendanceOn(DateTime(2026, 8, 5)), attendance);
      expect(item.attendanceOn(DateTime(2026, 8, 5, 22)), attendance);
    });

    // REQ-022: another day, month or year, or no attendance at all, finds nothing
    test('should return null when there is no attendance on the day', () {
      final item = MemberActivity(
        activity: activity(),
        attendances: [
          Attendance(
            id: 'att-1',
            activityId: 'act-1',
            memberId: 'mem-1',
            day: DateTime(2026, 8, 5),
            status: AttendanceStatus.pending,
          ),
        ],
      );

      expect(item.attendanceOn(DateTime(2026, 8, 6)), isNull);
      expect(item.attendanceOn(DateTime(2026, 9, 5)), isNull);
      expect(item.attendanceOn(DateTime(2027, 8, 5)), isNull);
      expect(MemberActivity(activity: activity()).attendanceOn(DateTime(2026, 8, 5)), isNull);
    });
  });

  group('MemberActivity.pollStatusAt', () {
    DateTime saoPaulo(int day, int hour, [int minute = 0]) =>
        ClubTimeZone.saoPaulo.instantOf(DateTime(2026, 12, day, hour, minute));

    /// Dinner of 12/20 with the deadline on 12/19 at 18:00.
    MemberActivity dinner({bool pollAnswered = false, DateTime? canceledAt}) => MemberActivity(
      activity: Activity(
        id: 'act-1',
        clubId: '',
        activityTypeId: '',
        typeName: 'Confraternização',
        name: 'Jantar de confraternização',
        startDate: DateTime(2026, 12, 20),
        endDate: DateTime(2026, 12, 20),
        points: 10,
        canceledAt: canceledAt,
      ),
      poll: poll(deadline: saoPaulo(19, 18)),
      pollAnswered: pollAnswered,
    );

    // REQ-090 C1: dinner of 12/20, deadline 12/19 at 18:00, no answer from João, at 17:59 of 12/19: the poll is
    // still waiting for his answer, with the deadline 12/19 at 18:00
    test('should be notAnswered one minute before the deadline without an answer', () {
      final item = dinner();

      expect(item.pollStatusAt(saoPaulo(19, 17, 59)), MemberPollStatus.notAnswered);
      expect(item.poll!.deadline, saoPaulo(19, 18));
    });

    // REQ-090 C2: same dinner, no answer from João, at 18:00 of 12/19: the poll is closed
    test('should be closed at the deadline without an answer', () {
      expect(dinner().pollStatusAt(saoPaulo(19, 18)), MemberPollStatus.closed);
    });

    // REQ-090 C3: same dinner, no answer from João, at 18:01 of 12/19: the poll is closed
    test('should be closed after the deadline without an answer', () {
      expect(dinner().pollStatusAt(saoPaulo(19, 18, 1)), MemberPollStatus.closed);
    });

    // REQ-090 C4: João answered "Vou" on 12/10, at 18:01 of 12/19: the poll is answered
    test('should stay answered after the deadline', () {
      expect(dinner(pollAnswered: true).pollStatusAt(saoPaulo(19, 18, 1)), MemberPollStatus.answered);
    });

    // REQ-090 C6: meeting of 12/23 without a poll: no poll status on the card
    test('should have no status without a poll', () {
      final meeting = MemberActivity(
        activity: Activity(
          id: 'act-2',
          clubId: '',
          activityTypeId: '',
          typeName: 'Reunião',
          name: 'Reunião de 23 de dezembro',
          startDate: DateTime(2026, 12, 23),
          endDate: DateTime(2026, 12, 23),
          points: 10,
        ),
      );

      expect(meeting.pollStatusAt(saoPaulo(19, 17, 59)), isNull);
    });

    // REQ-090: João answered before the deadline: answered while the poll is still open
    test('should be answered before the deadline', () {
      expect(dinner(pollAnswered: true).pollStatusAt(saoPaulo(10, 10)), MemberPollStatus.answered);
    });

    // REQ-090: a canceled activity is canceled, answered or not, before and after the deadline
    test('should be canceled when the activity is canceled', () {
      for (final pollAnswered in [false, true]) {
        final item = dinner(pollAnswered: pollAnswered, canceledAt: saoPaulo(15, 10));

        for (final now in [saoPaulo(16, 10), saoPaulo(19, 18, 1)]) {
          expect(item.pollStatusAt(now), MemberPollStatus.canceled, reason: 'answered: $pollAnswered, now: $now');
        }
      }
    });
  });
}
