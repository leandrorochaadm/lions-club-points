import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/mark_attendance.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

import '../../../helpers/member_attendance_fakes.dart';

void main() {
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

  group('MarkAttendance', () {
    late FakeMemberAttendanceRepository repository;
    late MarkAttendance markAttendance;

    setUp(() {
      repository = FakeMemberAttendanceRepository();
      markAttendance = MarkAttendance(repository);
    });

    // REQ-022: João marks the meeting of 08/05 worth 10 points: 1 pending attendance, 0 points in the ranking
    test('should mark the day of the activity and return no error when the repository saves it', () async {
      final result = await markAttendance(activity: meeting, day: DateTime(2026, 8, 5), today: DateTime(2026, 8, 5));

      expect(repository.calls, 1);
      expect(repository.marked, [(activityId: 'act-1', day: DateTime(2026, 8, 5))]);
      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
    });

    // REQ-022: the attendance refers to a day of the activity, whatever the time it was marked
    test('should send the day without time', () async {
      await markAttendance(activity: meeting, day: DateTime(2026, 8, 5, 23, 59), today: DateTime(2026, 8, 5));

      expect(repository.marked.single.day, DateTime(2026, 8, 5));
    });

    // REQ-022: a refused or failed mark is never reported as a saved attendance
    test('should return the result of the repository unchanged', () async {
      const answers = <Result<AttendanceMarkError?>>[
        Result.failure(NetworkFailure()),
        Result.success(AttendanceMarkError.activityNotFound),
      ];

      for (final answer in answers) {
        repository.result = answer;

        expect(await markAttendance(activity: meeting, day: DateTime(2026, 8, 5), today: DateTime(2026, 8, 5)), answer);
      }
    });

    // REQ-019: "Campanha do agasalho" of 20/12 registered on 02/12: João tries to mark on 02/12 and is refused
    test('should refuse without calling the repository when the activity day has not come', () async {
      final campaign = MemberActivity(
        activity: Activity(
          id: 'act-2',
          clubId: '',
          activityTypeId: '',
          typeName: 'Campanha',
          name: 'Campanha do agasalho',
          startDate: DateTime(2026, 12, 20),
          endDate: DateTime(2026, 12, 20),
          points: 10,
        ),
      );

      final result = await markAttendance(
        activity: campaign,
        day: DateTime(2026, 12, 20),
        today: DateTime(2026, 12, 2),
      );

      expect(result.valueOrNull, AttendanceMarkError.notOpenYet);
      expect(repository.calls, 0);
    });

    // REQ-019: meeting of 05/08: at 23h59 of 04/08 on the club clock (Rondônia) the mark is refused
    test('should refuse at 23h59 of the day before on the club clock', () async {
      final today = ClubTimeZone.portoVelho.localDateOf(DateTime.utc(2026, 8, 5, 3, 59));

      final result = await markAttendance(activity: meeting, day: DateTime(2026, 8, 5), today: today);

      expect(result.valueOrNull, AttendanceMarkError.notOpenYet);
      expect(repository.calls, 0);
    });

    // REQ-019: meeting of 05/08: at 0h00 of 05/08 on the club clock (Rondônia) João marks 1 pending attendance
    test('should mark at 0h00 of the activity day on the club clock', () async {
      final today = ClubTimeZone.portoVelho.localDateOf(DateTime.utc(2026, 8, 5, 4));

      final result = await markAttendance(activity: meeting, day: DateTime(2026, 8, 5), today: today);

      expect(result.valueOrNull, isNull);
      expect(repository.calls, 1);
      expect(repository.marked, [(activityId: 'act-1', day: DateTime(2026, 8, 5))]);
    });

    // REQ-020: meeting of 08/05, João marks on 09/03 (29 days later): 1 pending attendance
    test('should mark 29 days after the activity', () async {
      final result = await markAttendance(activity: meeting, day: DateTime(2026, 8, 5), today: DateTime(2026, 9, 3));

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      expect(repository.marked, [(activityId: 'act-1', day: DateTime(2026, 8, 5))]);
    });

    // REQ-020: meeting of 08/05, João marks at 23h59 of 09/04 on the club clock (Rondônia): 1 pending attendance
    test('should mark at 23h59 of the last day on the club clock', () async {
      final result = await markAttendance(
        activity: meeting,
        day: DateTime(2026, 8, 5),
        today: ClubTimeZone.portoVelho.localDateOf(DateTime.utc(2026, 9, 5, 3, 59)),
      );

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      expect(repository.marked, [(activityId: 'act-1', day: DateTime(2026, 8, 5))]);
    });

    // REQ-020: meeting of 08/05, João remembers on 10/20 (76 days later): refused, only the board registers it
    test('should refuse without calling the repository when the deadline has passed', () async {
      for (final today in [DateTime(2026, 9, 5), DateTime(2026, 10, 20)]) {
        final result = await markAttendance(activity: meeting, day: DateTime(2026, 8, 5), today: today);

        expect(result.valueOrNull, AttendanceMarkError.deadlinePassed);
      }
      expect(repository.calls, 0);
    });
  });
}
