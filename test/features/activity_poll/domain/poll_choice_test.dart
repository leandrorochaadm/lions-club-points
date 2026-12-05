import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';

void main() {
  group('PollChoice', () {
    // REQ-062: the only two answers are "Vou" and "Não vou"
    test('should offer only going and not going', () {
      expect(PollChoice.values, [PollChoice.going, PollChoice.notGoing]);
    });

    // REQ-062: each answer goes to the outside text and comes back
    test('should convert each value to and from its api value', () {
      expect(PollChoice.going.apiValue, 'going');
      expect(PollChoice.notGoing.apiValue, 'not_going');
      expect(PollChoice.fromApi('going'), PollChoice.going);
      expect(PollChoice.fromApi('not_going'), PollChoice.notGoing);
    });

    // REQ-062: an unknown outside text is refused
    test('should throw FormatException for an unknown value', () {
      expect(() => PollChoice.fromApi('maybe'), throwsFormatException);
      expect(() => PollChoice.fromApi('notGoing'), throwsFormatException);
    });
  });
}
