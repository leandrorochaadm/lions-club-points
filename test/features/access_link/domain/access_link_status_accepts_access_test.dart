import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';

void main() {
  group('AccessLinkStatus.acceptsAccess', () {
    // REQ-017: a used, expired or revoked link does not ask for WhatsApp nor password; only an active one does
    test('should accept access only for an active link', () {
      expect(AccessLinkStatus.active.acceptsAccess, isTrue);
      expect(AccessLinkStatus.used.acceptsAccess, isFalse);
      expect(AccessLinkStatus.expired.acceptsAccess, isFalse);
      expect(AccessLinkStatus.revoked.acceptsAccess, isFalse);
    });
  });
}
