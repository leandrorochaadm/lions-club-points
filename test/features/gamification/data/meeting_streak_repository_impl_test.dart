import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/gamification/data/datasources/meeting_streak_remote_data_source.dart';
import 'package:lions_club_points/features/gamification/data/repositories/meeting_streak_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements MeetingStreakRemoteDataSource {}

void main() {
  group('MeetingStreakRepositoryImpl', () {
    late _MockDataSource remote;
    late MeetingStreakRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = MeetingStreakRepositoryImpl(remote);
    });

    void answer(Future<List<MemberActivity>> Function() body) =>
        when(() => remote.streakActivities()).thenAnswer((_) => body());

    // REQ-081: meetings of 08/05, 08/12 and 08/19 approved: "3 reuniões seguidas"
    test('should return the meetings of the data source', () async {
      final meeting = MemberActivity(
        activity: Activity(
          id: 'act-05',
          clubId: '',
          activityTypeId: '',
          typeName: 'Reunião ordinária',
          name: 'Reunião de 5 de agosto',
          startDate: DateTime(2026, 8, 5),
          endDate: DateTime(2026, 8, 5),
          points: 5,
        ),
      );
      answer(() async => [meeting]);

      final result = await repository.streakActivities();

      expect(result.valueOrNull, [meeting]);
      verify(() => remote.streakActivities()).called(1);
    });

    // REQ-081: without connection the streak fails instead of showing 0
    test('should fail with NetworkFailure when offline', () async {
      answer(() async => throw const NetworkException());

      final result = await repository.streakActivities();

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(result.valueOrNull, isNull);
    });

    // REQ-081: a server error or an expired session is a failure, never a streak of 0
    test('should fail when the server answers with an error', () async {
      answer(() async => throw const UnexpectedException());
      final serverError = await repository.streakActivities();
      expect(serverError.failureOrNull, isA<UnexpectedFailure>());
      expect(serverError.valueOrNull, isNull);

      answer(() async => throw const PermissionDeniedException());
      final expired = await repository.streakActivities();
      expect(expired.failureOrNull, isA<PermissionDenied>());
      expect(expired.valueOrNull, isNull);
    });
  });
}
