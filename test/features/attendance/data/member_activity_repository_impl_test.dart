import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/data/datasources/member_activity_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/repositories/member_activity_repository_impl.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements MemberActivityRemoteDataSource {}

void main() {
  group('MemberActivityRepositoryImpl', () {
    late _MockDataSource remote;
    late MemberActivityRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = MemberActivityRepositoryImpl(remote);
    });

    void answer(Future<List<MemberActivity>> Function() body) => when(() => remote.list()).thenAnswer((_) => body());

    // REQ-018: the board registers the "Reunião de 5 de agosto" on 08/05: 1 Activity in João's list on 08/05
    test('should return the activities of the data source', () async {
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
      answer(() async => [meeting]);

      final result = await repository.list();

      expect(result.valueOrNull, [meeting]);
      verify(() => remote.list()).called(1);
    });

    // REQ-018: without connection the member's list fails instead of looking empty
    test('should fail with NetworkFailure when offline', () async {
      answer(() async => throw const NetworkException());

      final result = await repository.list();

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(result.valueOrNull, isNull);
    });

    // REQ-018: a server error or an expired session is a failure, never an empty list
    test('should fail when the server answers with an error', () async {
      answer(() async => throw const UnexpectedException());
      final serverError = await repository.list();
      expect(serverError.failureOrNull, isA<UnexpectedFailure>());
      expect(serverError.valueOrNull, isNull);

      answer(() async => throw const PermissionDeniedException());
      final expired = await repository.list();
      expect(expired.failureOrNull, isA<PermissionDenied>());
      expect(expired.valueOrNull, isNull);
    });
  });
}
