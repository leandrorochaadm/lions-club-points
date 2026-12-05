import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/push_subscription_save_outcome.dart';

void main() {
  group('PushSubscriptionSaveOutcome', () {
    // REQ-039: the answers of save_my_push_subscription are read from and written as the database spelling
    test('should convert the database values both ways', () {
      expect(PushSubscriptionSaveOutcome.fromApi('saved'), PushSubscriptionSaveOutcome.saved);
      expect(PushSubscriptionSaveOutcome.fromApi('not_board'), PushSubscriptionSaveOutcome.notBoard);
      expect(PushSubscriptionSaveOutcome.saved.apiValue, 'saved');
      expect(PushSubscriptionSaveOutcome.notBoard.apiValue, 'not_board');
    });

    // REQ-039: an unknown answer from the server is refused
    test('should throw a FormatException for an unknown value', () {
      expect(() => PushSubscriptionSaveOutcome.fromApi('whatever'), throwsFormatException);
    });
  });
}
