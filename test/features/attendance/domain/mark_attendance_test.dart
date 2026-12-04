import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/mark_attendance.dart';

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
      final result = await markAttendance(activity: meeting, day: DateTime(2026, 8, 5));

      expect(repository.calls, 1);
      expect(repository.marked, [(activityId: 'act-1', day: DateTime(2026, 8, 5))]);
      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
    });

    // REQ-022: the attendance refers to a day of the activity, whatever the time it was marked
    test('should send the day without time', () async {
      await markAttendance(activity: meeting, day: DateTime(2026, 8, 5, 23, 59));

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

        expect(await markAttendance(activity: meeting, day: DateTime(2026, 8, 5)), answer);
      }
    });
  });
}
