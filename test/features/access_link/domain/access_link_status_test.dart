import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';

void main() {
  group('AccessLinkStatus', () {
    // REQ-047: the status of an access link is read from and written to the outside spelling
    test('should convert the four statuses from and to the outside value', () {
      const values = {
        'active': AccessLinkStatus.active,
        'used': AccessLinkStatus.used,
        'expired': AccessLinkStatus.expired,
        'revoked': AccessLinkStatus.revoked,
      };

      for (final MapEntry(key: raw, value: status) in values.entries) {
        expect(AccessLinkStatus.fromApi(raw), status);
        expect(status.apiValue, raw);
      }
      expect(AccessLinkStatus.values, hasLength(values.length));
    });

    // REQ-047: an unknown status from outside is refused
    test('should throw a FormatException for an unknown status', () {
      expect(() => AccessLinkStatus.fromApi('canceled'), throwsFormatException);
    });
  });
}
