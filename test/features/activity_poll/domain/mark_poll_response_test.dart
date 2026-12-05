import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/domain/usecases/mark_poll_response.dart';

import '../../../helpers/poll_response_fakes.dart';
import '../../../helpers/poll_result_fakes.dart';

const _accepted = Success<PollAnswerError?>(null);
const _choiceMissing = Success<PollAnswerError?>(PollAnswerError.choiceMissing);
const _guestCountMissing = Success<PollAnswerError?>(PollAnswerError.guestCountMissing);
const _activityCanceled = Success<PollAnswerError?>(PollAnswerError.activityCanceled);

/// Pedro is the president, and a member of the club too.
const String _president = 'pedro';

/// The board cancels the dinner of 12/20 on 12/15.
final DateTime _canceledAt = DateTime.utc(2026, 12, 15, 15);

/// Result of the dinner of 12/20 before the board marks anything: João goes and takes 2; Antônio, Carlos and Pedro have
/// not answered.
PollResult _before() => PollResult(
  days: [dinnerDay],
  entries: [
    PollResultEntry(
      memberId: 'joao',
      fullName: 'João Silva',
      response: PollResponse(memberId: 'joao', choices: {dinnerDay: PollChoice.going}, guestCount: 2),
    ),
    const PollResultEntry(memberId: 'antonio', fullName: 'Antônio Ribeiro', response: null),
    const PollResultEntry(memberId: 'carlos', fullName: 'Carlos Menezes', response: null),
    const PollResultEntry(memberId: _president, fullName: 'Pedro Lima', response: null),
  ],
);

void main() {
  late FakePollResultRepository results;
  late MarkPollResponse useCase;

  setUp(() {
    results = FakePollResultRepository();
    useCase = MarkPollResponse(results);
  });

  Future<Result<PollAnswerError?>> mark(String memberId, Map<DateTime, PollChoice?> choices, {int? guestCount}) =>
      useCase(activity: dinnerActivity(), memberId: memberId, choices: choices, guestCount: guestCount);

  /// [before] with the single answer sent to the repository in place of the member's entry.
  PollResult afterMark(PollResult before) {
    final sent = results.marked.single;
    return PollResult(
      days: before.days,
      entries: [
        for (final entry in before.entries)
          if (entry.memberId == sent.memberId)
            PollResultEntry(
              memberId: entry.memberId,
              fullName: entry.fullName,
              response: PollResponse(memberId: sent.memberId, choices: sent.choices, guestCount: sent.guestCount),
            )
          else
            entry,
      ],
    );
  }

  group('MarkPollResponse', () {
    // REQ-069: the board marks "Vou" for Antônio, without a guest: 1 name less in "Sem resposta", Total de pessoas +1
    test('should send going with 0 guests for Antônio and add 1 person to the total', () async {
      final before = _before();

      final result = await mark('antonio', {dinnerDay: PollChoice.going}, guestCount: 0);

      expect(result, _accepted);
      expect(results.marked.single.activityId, 'a1');
      expect(results.marked.single.memberId, 'antonio');
      expect(results.marked.single.choices, {dinnerDay: PollChoice.going});
      expect(results.marked.single.guestCount, 0);
      final after = afterMark(before);
      expect(after.withoutResponse, hasLength(before.withoutResponse.length - 1));
      expect(after.withoutResponse.map((entry) => entry.memberId), isNot(contains('antonio')));
      expect(after.totalPeople, before.totalPeople + 1);
    });

    // REQ-069: the board calls Carlos and marks "Não vou": 1 name less in "Sem resposta", Total de pessoas +0
    test('should send not going with 0 guests for Carlos and keep the total', () async {
      final before = _before();

      final result = await mark('carlos', {dinnerDay: PollChoice.notGoing});

      expect(result, _accepted);
      expect(results.marked.single.memberId, 'carlos');
      expect(results.marked.single.choices, {dinnerDay: PollChoice.notGoing});
      expect(results.marked.single.guestCount, 0);
      final after = afterMark(before);
      expect(after.withoutResponse, hasLength(before.withoutResponse.length - 1));
      expect(after.withoutResponse.map((entry) => entry.memberId), isNot(contains('carlos')));
      expect(after.totalPeople, before.totalPeople);
    });

    // REQ-069: the president answers "Vou" and takes 1: Total de pessoas +2
    test('should let the president answer for himself and add 2 people to the total', () async {
      final before = _before();

      final result = await mark(_president, {dinnerDay: PollChoice.going}, guestCount: 1);

      expect(result, _accepted);
      expect(results.marked.single.memberId, _president);
      expect(results.marked.single.guestCount, 1);
      expect(afterMark(before).totalPeople, before.totalPeople + 2);
    });

    // REQ-069: deadline 12/19 at 18h00, at 19h00 Carlos calls and the board marks "Vou": 1 answer accepted
    test('should accept the mark after the poll deadline', () async {
      // The use case takes no poll nor clock: the deadline of [dinnerPoll] (12/19 at 18h00) never refuses the board.
      final result = await mark('carlos', {dinnerDay: PollChoice.going}, guestCount: 0);

      expect(result, _accepted);
      expect(results.marked, hasLength(1));
      expect(results.marked.single.memberId, 'carlos');
    });

    // REQ-069: the board marks "Não vou" with a typed number of 3: saved with 0 guests
    test('should send 0 guests when nobody is going even if a count was typed', () async {
      final result = await mark('carlos', {dinnerDay: PollChoice.notGoing}, guestCount: 3);

      expect(result, _accepted);
      expect(results.marked.single.guestCount, 0);
    });

    // REQ-069: the board marks "Vou" with the number blank: 0 answers saved, how many people warning
    test('should not call the repository and return guestCountMissing when going without guest count', () async {
      final result = await mark('antonio', {dinnerDay: PollChoice.going});

      expect(result, _guestCountMissing);
      expect(results.marked, isEmpty);
    });

    // REQ-069: the board sends without choosing: 0 answers saved
    test('should not call the repository and return choiceMissing when no choice was made', () async {
      final empty = await mark('antonio', {});
      final blankDay = await mark('antonio', {dinnerDay: null}, guestCount: 0);

      expect(empty, _choiceMissing);
      expect(blankDay, _choiceMissing);
      expect(results.marked, isEmpty);
    });

    // REQ-069: a day key with a time of day is read as 12/20 and sent without the time
    test('should match and send days without time of day', () async {
      final result = await mark('antonio', {DateTime(2026, 12, 20, 15): PollChoice.going}, guestCount: 0);

      expect(result, _accepted);
      expect(results.marked.single.choices, {dinnerDay: PollChoice.going});
    });

    // REQ-066: the board cannot mark an answer on a canceled activity
    test('should refuse a canceled activity with activityCanceled and not call the repository', () async {
      final result = await useCase(
        activity: dinnerActivity().copyWith(canceledAt: _canceledAt),
        memberId: 'carlos',
        choices: {dinnerDay: PollChoice.going},
        guestCount: 0,
      );

      expect(result, _activityCanceled);
      expect(results.marked, isEmpty);
    });

    // REQ-069: the repository refusal comes back as it came
    test('should pass on the repository error', () async {
      results.markResult = const Result<PollAnswerError?>.success(PollAnswerError.pollNotFound);

      final result = await mark('carlos', {dinnerDay: PollChoice.going}, guestCount: 0);

      expect(result, same(results.markResult));
      expect(results.marked, hasLength(1));
    });

    // REQ-069: without internet or permission, the repository failure comes back
    test('should pass on a repository failure', () async {
      const failure = PermissionDenied();
      results.markResult = const Result<PollAnswerError?>.failure(failure);

      final result = await mark('carlos', {dinnerDay: PollChoice.going}, guestCount: 0);

      expect(result.failureOrNull, same(failure));
      expect(results.marked, hasLength(1));
    });
  });
}
