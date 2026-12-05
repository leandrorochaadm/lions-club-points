import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/usecases/answer_activity_poll.dart';

import '../../../helpers/poll_response_fakes.dart';

const _activityCanceled = Success<PollAnswerError?>(PollAnswerError.activityCanceled);

/// The board cancels the dinner of 20/12 on 15/12.
final DateTime _canceledAt = DateTime.utc(2026, 12, 15, 15);

/// 16/12 at 10h00 on the São Paulo clock, before the 19/12 deadline of [dinnerPoll].
final DateTime _openedOn16th = DateTime.utc(2026, 12, 16, 13);

void main() {
  late FakePollResponseRepository responses;
  late AnswerActivityPoll useCase;

  setUp(() {
    responses = FakePollResponseRepository();
    useCase = AnswerActivityPoll(responses);
  });

  group('AnswerActivityPoll on a canceled activity', () {
    // REQ-066: João answered "Vou" on the dinner of 12/20, canceled on 12/15, and opens it on 12/16: 0 answers accepted
    test('should refuse with activityCanceled and not call the repository', () async {
      final result = await useCase(
        activity: dinnerActivity().copyWith(canceledAt: _canceledAt),
        poll: dinnerPoll,
        choices: {dinnerDay: PollChoice.notGoing},
        now: _openedOn16th,
      );

      expect(result, _activityCanceled);
      expect(responses.answered, isEmpty);
    });

    // REQ-066: a canceled activity refuses the answer even when the answer itself would be valid
    test('should refuse a complete going answer with activityCanceled', () async {
      final result = await useCase(
        activity: dinnerActivity().copyWith(canceledAt: _canceledAt),
        poll: dinnerPoll,
        choices: {dinnerDay: PollChoice.going},
        guestCount: 2,
        now: _openedOn16th,
      );

      expect(result, _activityCanceled);
      expect(responses.answered, isEmpty);
    });

    // REQ-066: a canceled activity refuses the answer before the answer is checked
    test('should refuse an answer without a choice with activityCanceled', () async {
      final result = await useCase(
        activity: dinnerActivity().copyWith(canceledAt: _canceledAt),
        poll: dinnerPoll,
        choices: {},
        now: _openedOn16th,
      );

      expect(result, _activityCanceled);
      expect(responses.answered, isEmpty);
    });

    // REQ-066: the same dinner not canceled, on 12/16, still accepts the answer
    test('should accept the answer when the activity is not canceled', () async {
      final result = await useCase(
        activity: dinnerActivity(),
        poll: dinnerPoll,
        choices: {dinnerDay: PollChoice.going},
        guestCount: 2,
        now: _openedOn16th,
      );

      expect(result, const Success<PollAnswerError?>(null));
      expect(responses.answered, hasLength(1));
    });
  });
}
