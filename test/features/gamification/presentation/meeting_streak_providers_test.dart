import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/gamification/data/datasources/meeting_streak_remote_data_source.dart';
import 'package:lions_club_points/features/gamification/data/repositories/meeting_streak_repository_impl.dart';
import 'package:lions_club_points/features/gamification/domain/entities/meeting_streak.dart';
import 'package:lions_club_points/features/gamification/domain/usecases/get_meeting_streak.dart';
import 'package:lions_club_points/features/gamification/presentation/providers/meeting_streak_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/member_access_fakes.dart';
import '../../../helpers/meeting_streak_fakes.dart';

class _MockSupabaseClient extends Mock implements SupabaseClient {}

MemberActivity _meeting(String id, DateTime date, {AttendanceStatus? status}) => MemberActivity(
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
    if (status != null) Attendance(id: 'att-$id', activityId: id, memberId: 'joao', day: date, status: status),
  ],
);

void main() {
  group('meeting streak providers', () {
    ProviderContainer containerWith(FakeMeetingStreakRepository repository, {required DateTime now}) {
      final container = ProviderContainer(
        retry: (count, error) => null,
        overrides: [
          meetingStreakRepositoryProvider.overrideWithValue(repository),
          nowProvider.overrideWithValue(now),
          // Without a member access the club clock is the São Paulo one.
          memberAccessRepositoryProvider.overrideWithValue(
            FakeMemberAccessRepository()..mineResult = const Result.success(null),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(myMeetingStreakProvider, (_, _) {});
      return container;
    }

    // REQ-081: the streak is wired from the Supabase client up to the use case
    test('should wire the data source, repository and use case to the graph', () {
      final container = ProviderContainer(
        overrides: [supabaseClientProvider.overrideWithValue(_MockSupabaseClient())],
      );
      addTearDown(container.dispose);

      expect(container.read(meetingStreakRemoteDataSourceProvider), isA<MeetingStreakRemoteDataSource>());
      expect(container.read(meetingStreakRepositoryProvider), isA<MeetingStreakRepositoryImpl>());
      expect(container.read(getMeetingStreakProvider), isA<GetMeetingStreak>());
    });

    // REQ-081: meetings of 08/05, 08/12 and 08/19 approved: "3 reuniões seguidas"
    test('should expose the streak of the member', () async {
      final repository = FakeMeetingStreakRepository()
        ..activities = [
          _meeting('19-08', DateTime(2026, 8, 19), status: AttendanceStatus.approved),
          _meeting('12-08', DateTime(2026, 8, 12), status: AttendanceStatus.approved),
          _meeting('05-08', DateTime(2026, 8, 5), status: AttendanceStatus.approved),
        ];

      final streak = await containerWith(
        repository,
        now: DateTime.utc(2026, 8, 20, 15),
      ).read(myMeetingStreakProvider.future);

      expect(streak, isA<MeetingStreak>());
      expect(streak.count, 3);
      expect(repository.calls, 1);
    });

    // REQ-081: 08/05 approved, 08/12 without attendance and the deadline over, 08/19 approved: "1 reunião seguida"
    test('should count with today on the club clock', () async {
      final repository = FakeMeetingStreakRepository()
        ..activities = [
          _meeting('19-08', DateTime(2026, 8, 19), status: AttendanceStatus.approved),
          _meeting('12-08', DateTime(2026, 8, 12)),
          _meeting('05-08', DateTime(2026, 8, 5), status: AttendanceStatus.approved),
        ];

      // 09/12 at noon in São Paulo: the deadline of 08/12 (09/11) is over.
      final overDeadline = await containerWith(
        repository,
        now: DateTime.utc(2026, 9, 12, 15),
      ).read(myMeetingStreakProvider.future);
      // 09/12 at 00:30 UTC is still 09/11 in São Paulo: the deadline of 08/12 is open.
      final openDeadline = await containerWith(
        repository,
        now: DateTime.utc(2026, 9, 12, 0, 30),
      ).read(myMeetingStreakProvider.future);

      expect(overDeadline.count, 1);
      expect(openDeadline.count, 2);
    });

    // REQ-081: when the meetings cannot be read the provider is in error, never a streak of 0
    test('should surface the failure', () async {
      final repository = FakeMeetingStreakRepository()..result = const Result.failure(NetworkFailure());
      final container = containerWith(repository, now: DateTime.utc(2026, 8, 20, 15));

      await expectLater(container.read(myMeetingStreakProvider.future), throwsA(isA<NetworkFailure>()));
      expect(container.read(myMeetingStreakProvider), isA<AsyncError<MeetingStreak>>());
      expect(container.read(myMeetingStreakProvider).error, isA<NetworkFailure>());
    });
  });
}
