import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_outcome.dart';

void main() {
  group('AccessLinkRedeemOutcome', () {
    // REQ-015: each answer of the database is read as its outcome and written back the same way
    test('should map each database value to its outcome', () {
      const values = {
        'redeemed': AccessLinkRedeemOutcome.redeemed,
        'link_not_valid': AccessLinkRedeemOutcome.linkNotValid,
        'whatsapp_in_use': AccessLinkRedeemOutcome.whatsAppInUse,
      };

      expect(AccessLinkRedeemOutcome.values, hasLength(values.length));
      for (final MapEntry(:key, :value) in values.entries) {
        expect(AccessLinkRedeemOutcome.fromApi(key), value);
        expect(value.apiValue, key);
      }
    });

    // REQ-015: an unknown answer of the database is never read as a saved access
    test('should throw a FormatException for an unknown value', () {
      expect(() => AccessLinkRedeemOutcome.fromApi('expired_link'), throwsFormatException);
      expect(() => AccessLinkRedeemOutcome.fromApi(''), throwsFormatException);
    });
  });
}
