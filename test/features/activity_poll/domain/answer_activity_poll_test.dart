import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/usecases/answer_activity_poll.dart';

import '../../../helpers/poll_response_fakes.dart';

const _accepted = Success<PollAnswerError?>(null);
const _choiceMissing = Success<PollAnswerError?>(PollAnswerError.choiceMissing);
const _guestCountMissing = Success<PollAnswerError?>(PollAnswerError.guestCountMissing);
const _pollClosed = Success<PollAnswerError?>(PollAnswerError.pollClosed);

void main() {
  late FakePollResponseRepository responses;
  late AnswerActivityPoll useCase;

  setUp(() {
    responses = FakePollResponseRepository();
    useCase = AnswerActivityPoll(responses);
  });

  Future<Result<PollAnswerError?>> answer(Map<DateTime, PollChoice?> choices, {int? guestCount, DateTime? now}) =>
      useCase(
        activity: dinnerActivity(),
        poll: dinnerPoll,
        choices: choices,
        guestCount: guestCount,
        now: now ?? beforeDinnerDeadline,
      );

  Future<void> expectAcceptedAt(DateTime now) async {
    final result = await answer({dinnerDay: PollChoice.going}, guestCount: 2, now: now);

    expect(result, _accepted);
    expect(responses.answered, hasLength(1));
  }

  Future<void> expectRefusedAt(DateTime now) async {
    final result = await answer({dinnerDay: PollChoice.going}, guestCount: 2, now: now);

    expect(result, _pollClosed);
    expect(responses.answered, isEmpty);
  }

  /// The single answer sent to the repository, as the response it records.
  PollResponse sent() => PollResponse(
    memberId: 'joao',
    choices: responses.answered.single.choices,
    guestCount: responses.answered.single.guestCount,
  );

  group('AnswerActivityPoll', () {
    // REQ-062: João answers "Vou" and takes 2: 3 people in the sum
    test('should send going with 2 guests and count 3 people when João takes 2', () async {
      final result = await answer({dinnerDay: PollChoice.going}, guestCount: 2);

      expect(result, _accepted);
      expect(responses.answered.single.activityId, 'a1');
      expect(responses.answered.single.choices, {dinnerDay: PollChoice.going});
      expect(responses.answered.single.guestCount, 2);
      expect(sent().peopleCount, 3);
    });

    // REQ-062: João answers "Vou" and takes 0: 1 person in the sum
    test('should accept going with 0 guests and count 1 person', () async {
      final result = await answer({dinnerDay: PollChoice.going}, guestCount: 0);

      expect(result, _accepted);
      expect(responses.answered.single.guestCount, 0);
      expect(sent().peopleCount, 1);
    });

    // REQ-062: João answers "Vou" and takes 1: 2 people in the sum
    test('should count 2 people when going with 1 guest', () async {
      final result = await answer({dinnerDay: PollChoice.going}, guestCount: 1);

      expect(result, _accepted);
      expect(responses.answered.single.guestCount, 1);
      expect(sent().peopleCount, 2);
    });

    // REQ-062: João answers "Vou" and takes 40: 41 people in the sum
    test('should accept 40 guests and count 41 people', () async {
      final result = await answer({dinnerDay: PollChoice.going}, guestCount: 40);

      expect(result, _accepted);
      expect(responses.answered.single.guestCount, 40);
      expect(sent().peopleCount, 41);
    });

    // REQ-062: João answers "Vou" with the number blank: 0 answers saved, how many people warning
    test('should not call the repository and return guestCountMissing when going without guest count', () async {
      final result = await answer({dinnerDay: PollChoice.going});

      expect(result, _guestCountMissing);
      expect(responses.answered, isEmpty);
    });

    // REQ-062: João answers "Não vou": 0 people in the sum, 0 numbers asked
    test('should send not going with 0 guests when guest count is not given', () async {
      final result = await answer({dinnerDay: PollChoice.notGoing});

      expect(result, _accepted);
      expect(responses.answered.single.choices, {dinnerDay: PollChoice.notGoing});
      expect(responses.answered.single.guestCount, 0);
      expect(sent().peopleCount, 0);
    });

    // REQ-062: "Não vou" with a typed number of 3 is saved with 0 guests
    test('should send 0 guests when nobody is going even if a count was typed', () async {
      final result = await answer({dinnerDay: PollChoice.notGoing}, guestCount: 3);

      expect(result, _accepted);
      expect(responses.answered.single.guestCount, 0);
    });

    // REQ-062: João sends without choosing: 0 answers saved, "Escolha se você vai." warning
    test('should not call the repository and return choiceMissing when no choice was made', () async {
      final empty = await answer({});
      final blankDay = await answer({dinnerDay: null}, guestCount: 2);

      expect(empty, _choiceMissing);
      expect(blankDay, _choiceMissing);
      expect(responses.answered, isEmpty);
    });

    // REQ-062: a day key with a time of day is read as 12/20 and sent without the time
    test('should match and send days without time of day', () async {
      final result = await answer({DateTime(2026, 12, 20, 15): PollChoice.going}, guestCount: 0);

      expect(result, _accepted);
      expect(responses.answered.single.choices, {dinnerDay: PollChoice.going});
    });

    // REQ-062: the repository answers that the poll was not found: passed on as it came
    test('should pass on the repository error', () async {
      responses.answerResult = const Result<PollAnswerError?>.success(PollAnswerError.pollNotFound);

      final result = await answer({dinnerDay: PollChoice.going}, guestCount: 2);

      expect(result, same(responses.answerResult));
      expect(responses.answered, hasLength(1));
    });

    // REQ-062: without internet or server, the repository failure comes back
    test('should pass on a repository failure', () async {
      const failure = NetworkFailure();
      responses.answerResult = const Result<PollAnswerError?>.failure(failure);

      final result = await answer({dinnerDay: PollChoice.going}, guestCount: 2);

      expect(result.failureOrNull, same(failure));
      expect(responses.answered, hasLength(1));
    });

    // REQ-063: João answers "Vou, levo 2" on Monday and changes to "Não vou" on Thursday, before the deadline: 1 answer,
    // "Não vou"
    test('should accept a changed answer before the deadline', () async {
      final monday = await answer({dinnerDay: PollChoice.going}, guestCount: 2, now: DateTime.utc(2026, 12, 14, 12));
      final thursday = await answer({dinnerDay: PollChoice.notGoing}, now: DateTime.utc(2026, 12, 17, 12));

      expect(monday, _accepted);
      expect(thursday, _accepted);
      expect(responses.answered, hasLength(2));
      expect(responses.answered.last.activityId, 'a1');
      expect(responses.answered.last.choices, {dinnerDay: PollChoice.notGoing});
      expect(responses.answered.last.guestCount, 0);
    });

    // REQ-063: deadline 12/19 at 18h00, João answers at 17h58: 1 answer accepted
    test('should accept the answer at 17h58', () => expectAcceptedAt(DateTime.utc(2026, 12, 19, 20, 58)));

    // REQ-063: deadline 12/19 at 18h00, João answers at 17h59: 1 answer accepted
    test('should accept the answer at 17h59', () => expectAcceptedAt(DateTime.utc(2026, 12, 19, 20, 59)));

    // REQ-063: deadline 12/19 at 18h00, João answers at 18h00: 0 answers accepted, "Enquete encerrada."
    test('should refuse the answer at the deadline', () => expectRefusedAt(DateTime.utc(2026, 12, 19, 21)));

    // REQ-063: deadline 12/19 at 18h00, João answers at 18h01: 0 answers accepted, "Enquete encerrada."
    test('should refuse the answer after the deadline', () => expectRefusedAt(DateTime.utc(2026, 12, 19, 21, 1)));

    // REQ-063: after the deadline, an answer without a choice is refused because the poll is closed
    test('should refuse a closed poll before checking the choices', () async {
      final result = await answer({}, now: DateTime.utc(2026, 12, 19, 21, 1));

      expect(result, _pollClosed);
      expect(responses.answered, isEmpty);
    });
  });
}
