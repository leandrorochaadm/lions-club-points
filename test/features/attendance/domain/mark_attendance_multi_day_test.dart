import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/mark_attendance.dart';

import '../../../helpers/member_attendance_fakes.dart';

void main() {
  final campaign = MemberActivity(
    activity: Activity(
      id: 'act-2',
      clubId: '',
      activityTypeId: '',
      typeName: 'Campanha',
      name: 'Campanha do agasalho',
      startDate: DateTime(2026, 12, 20),
      endDate: DateTime(2026, 12, 22),
      points: 10,
    ),
  );

  final meeting = MemberActivity(
    activity: Activity(
      id: 'act-1',
      clubId: '',
      activityTypeId: '',
      typeName: 'Reunião',
      name: 'Reunião de 5 de agosto',
      startDate: DateTime(2026, 8, 5),
      endDate: DateTime(2026, 8, 5),
      points: 10,
    ),
  );

  group('MarkAttendance on an activity of several days', () {
    late FakeMemberAttendanceRepository repository;
    late MarkAttendance markAttendance;

    setUp(() {
      repository = FakeMemberAttendanceRepository();
      markAttendance = MarkAttendance(repository);
    });

    // REQ-021: campaign from 12/20 to 12/22 worth 10 points, João marks the 3 days and the board approves: 3 attendances, 30 points
    test('should mark each of the three days of the campaign', () async {
      final days = [DateTime(2026, 12, 20), DateTime(2026, 12, 21), DateTime(2026, 12, 22)];

      for (final day in days) {
        final result = await markAttendance(activity: campaign, day: day, today: DateTime(2026, 12, 22));

        expect(result.isSuccess, isTrue);
        expect(result.valueOrNull, isNull);
      }

      expect(repository.marked, [for (final day in days) (activityId: 'act-2', day: day)]);
    });

    // REQ-021: on 12/20, João tries to mark day 21: 0 attendances on day 21
    test('should refuse the next day before it comes', () async {
      final result = await markAttendance(
        activity: campaign,
        day: DateTime(2026, 12, 21),
        today: DateTime(2026, 12, 20),
      );

      expect(result.valueOrNull, AttendanceMarkError.notOpenYet);
      expect(repository.calls, 0);
    });

    // REQ-021: on 12/21, João marks day 21: 1 pending attendance on day 21
    test('should mark the second day on its own date', () async {
      final result = await markAttendance(
        activity: campaign,
        day: DateTime(2026, 12, 21),
        today: DateTime(2026, 12, 21),
      );

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      expect(repository.marked, [(activityId: 'act-2', day: DateTime(2026, 12, 21))]);
    });

    // REQ-021: campaign from 12/20 to 12/22, João marks day 20 on 01/21: 1 pending attendance
    test('should mark the first day on the common deadline', () async {
      final result = await markAttendance(
        activity: campaign,
        day: DateTime(2026, 12, 20),
        today: DateTime(2027, 1, 21),
      );

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      expect(repository.marked, [(activityId: 'act-2', day: DateTime(2026, 12, 20))]);
    });

    // REQ-021: campaign from 12/20 to 12/22, on 01/22: marking any day is refused
    test('should refuse every day after the common deadline', () async {
      for (final day in [DateTime(2026, 12, 20), DateTime(2026, 12, 21), DateTime(2026, 12, 22)]) {
        final result = await markAttendance(activity: campaign, day: day, today: DateTime(2027, 1, 22));

        expect(result.valueOrNull, AttendanceMarkError.deadlinePassed);
      }
      expect(repository.calls, 0);
    });

    // REQ-021: campaign from 12/20 to 12/22, days 12/19 and 12/23 are not part of it: refused
    test('should refuse a day outside the activity', () async {
      for (final day in [DateTime(2026, 12, 19), DateTime(2026, 12, 23)]) {
        for (final today in [DateTime(2026, 12, 2), DateTime(2026, 12, 23), DateTime(2027, 1, 22)]) {
          final result = await markAttendance(activity: campaign, day: day, today: today);

          expect(result.valueOrNull, AttendanceMarkError.notActivityDay);
        }
      }
      expect(repository.calls, 0);
    });

    // REQ-021: the first and the last day of the campaign (12/20 and 12/22) are accepted
    test('should accept the first and the last day', () async {
      for (final day in [DateTime(2026, 12, 20), DateTime(2026, 12, 22)]) {
        final result = await markAttendance(activity: campaign, day: day, today: DateTime(2026, 12, 22));

        expect(result.isSuccess, isTrue);
        expect(result.valueOrNull, isNull);
      }
      expect(repository.calls, 2);
    });

    // REQ-021: a mark of 12/21 at 23h59 refers to day 12/21
    test('should send the day without time on a multi-day activity', () async {
      await markAttendance(activity: campaign, day: DateTime(2026, 12, 21, 23, 59), today: DateTime(2026, 12, 21));

      expect(repository.marked.single.day, DateTime(2026, 12, 21));
    });

    // REQ-021: the meeting of 08/05 has only one day: 08/06 is refused
    test('should refuse another day of a single-day activity', () async {
      final result = await markAttendance(activity: meeting, day: DateTime(2026, 8, 6), today: DateTime(2026, 8, 6));

      expect(result.valueOrNull, AttendanceMarkError.notActivityDay);
      expect(repository.calls, 0);
    });
  });
}
