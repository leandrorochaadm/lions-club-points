import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/data/datasources/poll_response_remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/data/repositories/poll_response_repository_impl.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements PollResponseRemoteDataSource {}

void main() {
  group('PollResponseRepositoryImpl', () {
    final choices = {DateTime(2026, 12, 20): PollChoice.going};
    late _MockDataSource remote;
    late PollResponseRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = PollResponseRepositoryImpl(remote);
    });

    void onAnswer(Future<PollAnswerError?> Function() body) => when(
      () => remote.answer(activityId: 'a1', choices: choices, guestCount: 2),
    ).thenAnswer((_) => body());

    Future<Result<PollAnswerError?>> answer() => repository.answer(activityId: 'a1', choices: choices, guestCount: 2);

    // REQ-062: the answer and the saved response come back from the data source
    test('should return the data source answer', () async {
      final response = PollResponse(memberId: 'm1', choices: choices, guestCount: 2);
      onAnswer(() async => null);
      when(() => remote.mine('a1')).thenAnswer((_) async => response);

      expect(await answer(), const Success<PollAnswerError?>(null));
      expect(await repository.mine('a1'), Success<PollResponse?>(response));
      verify(() => remote.answer(activityId: 'a1', choices: choices, guestCount: 2)).called(1);

      onAnswer(() async => PollAnswerError.choiceMissing);
      expect(await answer(), const Success<PollAnswerError?>(PollAnswerError.choiceMissing));
    });

    // REQ-062: an unknown result or lack of internet becomes a failure
    test('should return a failure when the data source throws', () async {
      onAnswer(() async => throw const UnexpectedException());
      when(() => remote.mine('a1')).thenAnswer((_) async => throw const UnexpectedException());
      expect((await answer()).failureOrNull, isA<UnexpectedFailure>());
      expect((await repository.mine('a1')).failureOrNull, isA<UnexpectedFailure>());

      onAnswer(() async => throw const NetworkException());
      when(() => remote.mine('a1')).thenAnswer((_) async => throw const NetworkException());
      expect((await answer()).failureOrNull, isA<NetworkFailure>());
      expect((await repository.mine('a1')).failureOrNull, isA<NetworkFailure>());
    });
  });
}
