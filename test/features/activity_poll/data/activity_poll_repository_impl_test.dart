import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/data/datasources/activity_poll_remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/data/repositories/activity_poll_repository_impl.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements ActivityPollRemoteDataSource {}

void main() {
  group('ActivityPollRepositoryImpl', () {
    final deadline = DateTime.utc(2026, 12, 19, 22);
    late _MockDataSource remote;
    late ActivityPollRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = ActivityPollRepositoryImpl(remote);
    });

    void answer(Future<ActivityPoll> Function() body) => when(
      () => remote.create(clubId: 'club-modelo', activityId: 'a1', deadline: deadline),
    ).thenAnswer((_) => body());

    Future<Result<ActivityPoll>> create() =>
        repository.create(clubId: 'club-modelo', activityId: 'a1', deadline: deadline);

    // REQ-058: the stored poll comes back from the data source
    test('should return the created poll', () async {
      final poll = ActivityPoll(id: 'p1', activityId: 'a1', deadline: deadline);
      answer(() async => poll);

      expect(await create(), Success(poll));
      verify(() => remote.create(clubId: 'club-modelo', activityId: 'a1', deadline: deadline)).called(1);
    });

    // REQ-058: refusals and lack of internet become failures
    test('should return a failure when the data source throws', () async {
      answer(() async => throw const PermissionDeniedException());
      expect((await create()).failureOrNull, isA<PermissionDenied>());

      answer(() async => throw const DuplicateException());
      final duplicate = (await create()).failureOrNull;
      expect(duplicate, isA<Duplicate>());
      expect(duplicate!.message, 'Este dado já está cadastrado.');

      answer(() async => throw const ValidationException());
      expect((await create()).failureOrNull, isA<ValidationFailure>());

      answer(() async => throw const NetworkException());
      expect((await create()).failureOrNull, isA<NetworkFailure>());
    });

    // REQ-059: the poll of the activity, or none, comes back from the data source
    test('should return the poll of the activity', () async {
      final poll = ActivityPoll(id: 'p1', activityId: 'a1', deadline: deadline);
      when(() => remote.ofActivity('a1')).thenAnswer((_) async => poll);
      when(() => remote.ofActivity('a2')).thenAnswer((_) async => null);

      expect((await repository.ofActivity('a1')).valueOrNull, poll);
      expect(await repository.ofActivity('a2'), const Success<ActivityPoll?>(null));
    });

    // REQ-059: a failed read becomes a failure
    test('should return a failure when the poll cannot be read', () async {
      when(() => remote.ofActivity('a1')).thenAnswer((_) async => throw const NetworkException());

      expect((await repository.ofActivity('a1')).failureOrNull, isA<NetworkFailure>());
    });

    // REQ-059: the restarted poll comes back with the new deadline
    test('should return the restarted poll', () async {
      final poll = ActivityPoll(id: 'p1', activityId: 'a1', deadline: deadline);
      when(() => remote.restart(activityId: 'a1', deadline: deadline)).thenAnswer((_) async => poll);

      expect(await repository.restart(activityId: 'a1', deadline: deadline), Success(poll));
      verify(() => remote.restart(activityId: 'a1', deadline: deadline)).called(1);
    });

    // REQ-059: a refused or offline restart becomes a failure
    test('should return a failure when the restart throws', () async {
      void answer(Exception error) =>
          when(() => remote.restart(activityId: 'a1', deadline: deadline)).thenAnswer((_) async => throw error);

      answer(const PermissionDeniedException());
      expect((await repository.restart(activityId: 'a1', deadline: deadline)).failureOrNull, isA<PermissionDenied>());

      answer(const NetworkException());
      expect((await repository.restart(activityId: 'a1', deadline: deadline)).failureOrNull, isA<NetworkFailure>());
    });
  });
}
