import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';

void main() {
  group('PollAnswerError', () {
    // REQ-062: each refusal reason goes to the outside text and comes back (REQ-066: canceled activity included)
    test('should convert each value to and from its api value', () {
      const apiValues = {
        PollAnswerError.choiceMissing: 'choice_missing',
        PollAnswerError.guestCountMissing: 'guest_count_missing',
        PollAnswerError.pollNotFound: 'poll_not_found',
        PollAnswerError.pollClosed: 'poll_closed',
        PollAnswerError.activityCanceled: 'activity_canceled',
      };

      expect(PollAnswerError.values, apiValues.keys);
      for (final MapEntry(key: error, value: apiValue) in apiValues.entries) {
        expect(error.apiValue, apiValue);
        expect(PollAnswerError.fromApi(apiValue), error);
      }
    });

    // REQ-062: an unknown outside text is refused
    test('should throw FormatException for an unknown value', () {
      expect(() => PollAnswerError.fromApi('something_else'), throwsFormatException);
      expect(() => PollAnswerError.fromApi('choiceMissing'), throwsFormatException);
    });
  });
}
