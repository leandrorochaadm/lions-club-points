import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/data/datasources/poll_result_remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/data/repositories/poll_result_repository_impl.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_result_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements PollResultRemoteDataSource {}

void main() {
  group('PollResultRepositoryImpl', () {
    late _MockDataSource remote;
    late PollResultRepository repository;

    setUp(() {
      remote = _MockDataSource();
      repository = PollResultRepositoryImpl(remote);
    });

    // REQ-067: dinner of 12/20 with João "going" and 2 guests and Maria "not going" comes back from the data source
    test('should return the entries of the data source', () async {
      final entries = [
        PollResultEntry(
          memberId: 'joao',
          fullName: 'João Silva',
          response: PollResponse(memberId: 'joao', choices: {DateTime(2026, 12, 20): PollChoice.going}, guestCount: 2),
        ),
        PollResultEntry(
          memberId: 'maria',
          fullName: 'Maria Souza',
          response: PollResponse(
            memberId: 'maria',
            choices: {DateTime(2026, 12, 20): PollChoice.notGoing},
            guestCount: 0,
          ),
        ),
      ];
      when(() => remote.ofActivity('a1')).thenAnswer((_) async => entries);

      expect(await repository.ofActivity('a1'), Success<List<PollResultEntry>>(entries));
      verify(() => remote.ofActivity('a1')).called(1);
    });

    // REQ-067: a member asking for the result is refused
    test('should return PermissionDenied when the server refuses', () async {
      when(() => remote.ofActivity('a1')).thenAnswer((_) async => throw const PermissionDeniedException());

      expect((await repository.ofActivity('a1')).failureOrNull, isA<PermissionDenied>());
    });

    // REQ-067: an unknown result or lack of internet becomes a failure
    test('should return a failure when the data source throws', () async {
      when(() => remote.ofActivity('a1')).thenAnswer((_) async => throw const UnexpectedException());
      expect((await repository.ofActivity('a1')).failureOrNull, isA<UnexpectedFailure>());

      when(() => remote.ofActivity('a1')).thenAnswer((_) async => throw const NetworkException());
      expect((await repository.ofActivity('a1')).failureOrNull, isA<NetworkFailure>());
    });

    group('mark', () {
      final choices = {DateTime(2026, 12, 20): PollChoice.going};

      void onMark(Future<PollAnswerError?> Function() body) => when(
        () => remote.mark(activityId: 'a1', memberId: 'antonio', choices: choices, guestCount: 0),
      ).thenAnswer((_) => body());

      Future<Result<PollAnswerError?>> mark() =>
          repository.mark(activityId: 'a1', memberId: 'antonio', choices: choices, guestCount: 0);

      // REQ-069: the board marks "Vou" for Antônio, without a guest: the data source answer comes back
      test('should return the data source answer', () async {
        onMark(() async => null);

        expect(await mark(), const Success<PollAnswerError?>(null));
        verify(() => remote.mark(activityId: 'a1', memberId: 'antonio', choices: choices, guestCount: 0)).called(1);

        onMark(() async => PollAnswerError.activityCanceled);
        expect(await mark(), const Success<PollAnswerError?>(PollAnswerError.activityCanceled));
      });

      // REQ-069: a member, or the board of another club, is refused
      test('should return PermissionDenied when the server refuses', () async {
        onMark(() async => throw const PermissionDeniedException());

        expect((await mark()).failureOrNull, isA<PermissionDenied>());
      });

      // REQ-069: an unknown result or lack of internet becomes a failure
      test('should return a failure when the data source throws', () async {
        onMark(() async => throw const UnexpectedException());
        expect((await mark()).failureOrNull, isA<UnexpectedFailure>());

        onMark(() async => throw const NetworkException());
        expect((await mark()).failureOrNull, isA<NetworkFailure>());
      });
    });
  });
}
