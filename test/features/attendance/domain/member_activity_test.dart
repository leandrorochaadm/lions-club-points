import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';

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
}
