import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';

void main() {
  // Issued at 10:00 of 03/12 in Brasília (13:00 UTC).
  AccessLink link({DateTime? usedAt, DateTime? revokedAt}) => AccessLink(
    id: 'l1',
    clubId: 'club-modelo',
    memberId: 'm-joao',
    createdAt: DateTime.utc(2026, 12, 3, 13),
    usedAt: usedAt,
    revokedAt: revokedAt,
  );

  group('AccessLink expiry', () {
    // REQ-048: issued at 10:00 of 03/12 and opened at 9:58 of 04/12: the link is still active
    test('should be active at 9h58 of the next day', () {
      expect(link().statusAt(DateTime.utc(2026, 12, 4, 12, 58)), AccessLinkStatus.active);
    });

    // REQ-048: issued at 10:00 of 03/12 and opened at 9:59 of 04/12: the link is still active
    test('should be active at 9h59 of the next day', () {
      expect(link().statusAt(DateTime.utc(2026, 12, 4, 12, 59)), AccessLinkStatus.active);
    });

    // REQ-048: opened at 9:59:59 of 04/12, one second before 24 hours: the link is still active
    test('should be active one second before 24 hours', () {
      expect(link().statusAt(DateTime.utc(2026, 12, 4, 12, 59, 59)), AccessLinkStatus.active);
    });

    // REQ-048: issued at 10:00 of 03/12 and opened at 10:00 of 04/12: the link is expired
    test('should be expired at exactly 24 hours', () {
      expect(link().statusAt(DateTime.utc(2026, 12, 4, 13)), AccessLinkStatus.expired);
    });

    // REQ-048: issued at 10:00 of 03/12 and opened at 10:01 of 04/12: the link is expired
    test('should be expired at 10h01 of the next day', () {
      expect(link().statusAt(DateTime.utc(2026, 12, 4, 13, 1)), AccessLinkStatus.expired);
    });

    // REQ-048: used at 15:00 of 03/12 and opened again at 15:10 of 03/12: the link is used
    test('should be used when opened again after use', () {
      final used = link(usedAt: DateTime.utc(2026, 12, 3, 18));

      expect(used.statusAt(DateTime.utc(2026, 12, 3, 18, 10)), AccessLinkStatus.used);
    });

    // REQ-048: a used link opened after 24 hours is still reported as used
    test('should stay used after 24 hours', () {
      final used = link(usedAt: DateTime.utc(2026, 12, 3, 18));

      expect(used.statusAt(DateTime.utc(2026, 12, 4, 13, 1)), AccessLinkStatus.used);
    });

    // REQ-048: a link canceled within the 24 hours is revoked
    test('should be revoked when canceled', () {
      final revoked = link(revokedAt: DateTime.utc(2026, 12, 3, 13, 2));

      expect(revoked.statusAt(DateTime.utc(2026, 12, 3, 13, 5)), AccessLinkStatus.revoked);
    });

    // REQ-048: the 24 hours are counted between instants, in local time or UTC
    test('should compare instants, not wall clock', () {
      expect(link().statusAt(DateTime.utc(2026, 12, 4, 13).toLocal()), AccessLinkStatus.expired);
      expect(link().expiresAt, DateTime.utc(2026, 12, 4, 13));
      expect(AccessLink.validity, const Duration(hours: 24));
    });
  });
}
