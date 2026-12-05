import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/gamification/domain/entities/meeting_streak.dart';
import 'package:lions_club_points/features/gamification/domain/usecases/get_meeting_streak.dart';

import '../../../helpers/meeting_streak_fakes.dart';

MemberActivity _approvedMeeting(String id, DateTime date) => MemberActivity(
  activity: Activity(
    id: id,
    clubId: '',
    activityTypeId: '',
    typeName: 'Reunião ordinária',
    name: 'Reunião de $id',
    startDate: date,
    endDate: date,
    points: 5,
  ),
  attendances: [
    Attendance(id: 'att-$id', activityId: id, memberId: 'joao', day: date, status: AttendanceStatus.approved),
  ],
);

void main() {
  group('GetMeetingStreak', () {
    // REQ-081: meetings of 08/05, 08/12 and 08/19 approved: "3 reuniões seguidas"
    test('should count the streak from the meetings of the repository', () async {
      final meetings = [
        _approvedMeeting('19-08', DateTime(2026, 8, 19)),
        _approvedMeeting('12-08', DateTime(2026, 8, 12)),
        _approvedMeeting('05-08', DateTime(2026, 8, 5)),
      ];
      final repository = FakeMeetingStreakRepository()..activities = meetings;

      final result = await GetMeetingStreak(repository)(today: DateTime(2026, 8, 20));

      expect(result.valueOrNull?.count, 3);
      expect(result.valueOrNull, MeetingStreak.from(activities: meetings, today: DateTime(2026, 8, 20)));
      expect(repository.calls, 1);
    });

    // REQ-081: when the meetings cannot be read the streak fails instead of showing 0
    test('should pass the failure of the repository on', () async {
      final repository = FakeMeetingStreakRepository()..result = const Result.failure(NetworkFailure());

      final result = await GetMeetingStreak(repository)(today: DateTime(2026, 8, 20));

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(result.valueOrNull, isNull);
    });
  });
}
