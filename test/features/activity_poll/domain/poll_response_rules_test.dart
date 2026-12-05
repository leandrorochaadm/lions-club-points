import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response_rules.dart';

import '../../../helpers/poll_response_fakes.dart';

PollAnswerError? _check(Map<DateTime, PollChoice?> choices, {int? guestCount, DateTime? endDate}) =>
    PollResponseRules.check(
      activity: dinnerActivity(endDate: endDate),
      choices: choices,
      guestCount: guestCount,
    );

void main() {
  group('PollResponseRules.check', () {
    // REQ-062: the number of guests is zero or more
    test('should have 0 as the minimum guest count', () {
      expect(PollResponseRules.minGuestCount, 0);
    });

    // REQ-062: João answers "Vou" and takes 0, 1, 2 or 40: accepted, with no upper limit
    test('should accept going with any guest count from 0 up', () {
      for (final guestCount in [0, 1, 2, 40]) {
        expect(_check({dinnerDay: PollChoice.going}, guestCount: guestCount), isNull, reason: '$guestCount guests');
      }
    });

    // REQ-062: João answers "Vou" with the number blank: how many people warning
    test('should return guestCountMissing when going without guest count', () {
      expect(_check({dinnerDay: PollChoice.going}), PollAnswerError.guestCountMissing);
    });

    // REQ-062: a negative number with "Vou" counts as a missing number
    test('should return guestCountMissing when guest count is below 0', () {
      expect(_check({dinnerDay: PollChoice.going}, guestCount: -1), PollAnswerError.guestCountMissing);
    });

    // REQ-062: João answers "Não vou": 0 numbers asked
    test('should not ask for a guest count when not going', () {
      for (final guestCount in [null, 0, 3, -1]) {
        expect(_check({dinnerDay: PollChoice.notGoing}, guestCount: guestCount), isNull, reason: '$guestCount');
      }
    });

    // REQ-062: João sends without choosing: "Escolha se você vai." warning
    test('should return choiceMissing when no choice was made', () {
      expect(_check({}, guestCount: 0), PollAnswerError.choiceMissing);
      expect(_check({dinnerDay: null}, guestCount: 0), PollAnswerError.choiceMissing);
    });

    // REQ-062: a choice for 12/21 on the dinner of 12/20 is refused
    test('should return choiceMissing when a day is outside the activity', () {
      final outside = DateTime(2026, 12, 21);

      expect(_check({outside: PollChoice.going}, guestCount: 0), PollAnswerError.choiceMissing);
      expect(
        _check({dinnerDay: PollChoice.going, outside: PollChoice.notGoing}, guestCount: 0),
        PollAnswerError.choiceMissing,
      );
    });

    // REQ-062: without a choice and without a number, the choice warning comes first
    test('should return choiceMissing before guestCountMissing', () {
      expect(_check({}), PollAnswerError.choiceMissing);
      expect(
        _check({dinnerDay: PollChoice.going, DateTime(2026, 12, 21): null}, endDate: DateTime(2026, 12, 21)),
        PollAnswerError.choiceMissing,
      );
    });

    // REQ-062: a day key with a time of day is read as the day 12/20
    test('should match days without time of day', () {
      expect(_check({DateTime(2026, 12, 20, 15): PollChoice.going}, guestCount: 0), isNull);
    });

    // REQ-062: every day of the activity needs "Vou" or "Não vou"
    test('should return choiceMissing when a day of the activity has no choice', () {
      expect(
        _check({dinnerDay: PollChoice.going}, guestCount: 0, endDate: DateTime(2026, 12, 21)),
        PollAnswerError.choiceMissing,
      );
    });

    // REQ-062: any "Vou" among the days requires the number of guests
    test('should require the guest count when going on any day', () {
      final choices = {dinnerDay: PollChoice.notGoing, DateTime(2026, 12, 21): PollChoice.going};

      expect(_check(choices, endDate: DateTime(2026, 12, 21)), PollAnswerError.guestCountMissing);
      expect(_check(choices, guestCount: 2, endDate: DateTime(2026, 12, 21)), isNull);
    });
  });
}
