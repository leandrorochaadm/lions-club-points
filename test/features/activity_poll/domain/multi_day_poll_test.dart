import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/usecases/answer_activity_poll.dart';

import '../../../helpers/poll_response_fakes.dart' show FakePollResponseRepository;

const _accepted = Success<PollAnswerError?>(null);
const _choiceMissing = Success<PollAnswerError?>(PollAnswerError.choiceMissing);
const _pollClosed = Success<PollAnswerError?>(PollAnswerError.pollClosed);

final _day20 = DateTime(2026, 12, 20);
final _day21 = DateTime(2026, 12, 21);
final _day22 = DateTime(2026, 12, 22);

final _campaign = Activity(
  id: 'a-campaign',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Campanha',
  name: 'Campanha do agasalho',
  startDate: _day20,
  endDate: _day22,
  points: 10,
);

/// 18/12 at 20h00 in São Paulo.
final _deadline = DateTime.utc(2026, 12, 18, 23);

final _poll = ActivityPoll(id: 'p-campaign', activityId: 'a-campaign', deadline: _deadline);

final _beforeDeadline = DateTime.utc(2026, 12, 2, 12);

final _goingOn21 = {_day20: PollChoice.notGoing, _day21: PollChoice.going, _day22: PollChoice.notGoing};

final _goingOn21And22 = {_day20: PollChoice.notGoing, _day21: PollChoice.going, _day22: PollChoice.going};

void main() {
  late FakePollResponseRepository responses;
  late AnswerActivityPoll useCase;

  setUp(() {
    responses = FakePollResponseRepository();
    useCase = AnswerActivityPoll(responses);
  });

  Future<Result<PollAnswerError?>> answer(Map<DateTime, PollChoice?> choices, {int? guestCount, DateTime? now}) =>
      useCase(activity: _campaign, poll: _poll, choices: choices, guestCount: guestCount, now: now ?? _beforeDeadline);

  /// The single answer sent to the repository, as the response it records.
  PollResponse sent() => PollResponse(
    memberId: 'joao',
    choices: responses.answered.single.choices,
    guestCount: responses.answered.single.guestCount,
  );

  group('AnswerActivityPoll with an activity of many days', () {
    // REQ-064: campaign from 12/20 to 12/22, João marks "Vou" on the 21st, "Não vou" on the 20th and 22nd, and takes 2:
    // 1 answer with 3 days and 2 guests
    test('should send 1 answer with 3 days and 2 guests for the campaign', () async {
      final result = await answer(_goingOn21, guestCount: 2);

      expect(result, _accepted);
      expect(responses.answered, hasLength(1));
      expect(responses.answered.single.activityId, 'a-campaign');
      expect(responses.answered.single.choices, _goingOn21);
      expect(responses.answered.single.guestCount, 2);
      expect(sent().peopleCount, 3);
    });

    // REQ-064: João marks only the 20th and the 21st, the 22nd is missing: 0 answers saved
    test('should return choiceMissing when one of the 3 days has no choice', () async {
      final result = await answer({_day20: PollChoice.notGoing, _day21: PollChoice.going}, guestCount: 2);

      expect(result, _choiceMissing);
      expect(responses.answered, isEmpty);
    });

    // REQ-064: 12/23, outside the campaign, along with the 3 days: 0 answers saved
    test('should return choiceMissing when a day is outside the campaign', () async {
      final result = await answer({..._goingOn21, DateTime(2026, 12, 23): PollChoice.going}, guestCount: 2);

      expect(result, _choiceMissing);
      expect(responses.answered, isEmpty);
    });

    // REQ-064: "Não vou" on the 3 days without a number: 1 answer with 0 guests
    test('should send 0 guests when not going on any day', () async {
      final result = await answer({
        _day20: PollChoice.notGoing,
        _day21: PollChoice.notGoing,
        _day22: PollChoice.notGoing,
      });

      expect(result, _accepted);
      expect(responses.answered, hasLength(1));
      expect(responses.answered.single.guestCount, 0);
      expect(sent().peopleCount, 0);
    });

    // REQ-064: deadline 12/18 at 20h00, João changes the 22nd at 19h59 of 12/18: 1 answer changed
    test('should accept changing day 22 at 19h59 of the deadline day', () async {
      final result = await answer(_goingOn21And22, guestCount: 2, now: DateTime.utc(2026, 12, 18, 22, 59));

      expect(result, _accepted);
      expect(responses.answered, hasLength(1));
      expect(responses.answered.single.choices, _goingOn21And22);
      expect(responses.answered.single.guestCount, 2);
    });

    // REQ-064: deadline 12/18 at 20h00, João tries to change the 22nd at 20h00 of 12/18: 0 changes, the 3 days closed
    test('should refuse changing any day at the deadline', () async {
      for (final day in [_day20, _day21, _day22]) {
        final result = await answer({..._goingOn21, day: PollChoice.going}, guestCount: 2, now: _deadline);

        expect(result, _pollClosed);
      }

      expect(responses.answered, isEmpty);
    });
  });
}
