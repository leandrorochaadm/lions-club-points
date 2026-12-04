import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_revoke_outcome.dart';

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

  group('AccessLink.canRevokeAt', () {
    // REQ-049: João's link sent to the group by mistake, active, and the board cancels it: the link can be canceled
    test('should allow revoking an active link', () {
      expect(link().canRevokeAt(DateTime.utc(2026, 12, 3, 13, 5)), isTrue);
    });

    // REQ-049: João's link already used: 0 "Cancelar link" buttons
    test('should not allow revoking a used link', () {
      final used = link(usedAt: DateTime.utc(2026, 12, 3, 18));

      expect(used.canRevokeAt(DateTime.utc(2026, 12, 3, 18, 10)), isFalse);
    });

    // REQ-049: a link already canceled is not active and cannot be canceled again
    test('should not allow revoking a revoked link', () {
      final revoked = link(revokedAt: DateTime.utc(2026, 12, 3, 13, 2));

      expect(revoked.canRevokeAt(DateTime.utc(2026, 12, 3, 13, 5)), isFalse);
    });

    // REQ-049: at exactly 24 hours the link is no longer active
    test('should not allow revoking at exactly 24 hours', () {
      expect(link().canRevokeAt(DateTime.utc(2026, 12, 4, 13)), isFalse);
    });

    // REQ-049: one second before 24 hours the link is still active
    test('should allow revoking one second before 24 hours', () {
      expect(link().canRevokeAt(DateTime.utc(2026, 12, 4, 12, 59, 59)), isTrue);
    });

    // REQ-049: an expired link cannot be canceled
    test('should not allow revoking an expired link', () {
      expect(link().canRevokeAt(DateTime.utc(2026, 12, 4, 13, 1)), isFalse);
    });
  });

  group('AccessLinkRevokeOutcome', () {
    // REQ-049: the answer of the database to a cancellation is read as an outcome
    test('should read the revoke outcome from the database text', () {
      expect(AccessLinkRevokeOutcome.fromApi('revoked'), AccessLinkRevokeOutcome.revoked);
      expect(AccessLinkRevokeOutcome.fromApi('not_active'), AccessLinkRevokeOutcome.notActive);
      expect(AccessLinkRevokeOutcome.revoked.apiValue, 'revoked');
      expect(AccessLinkRevokeOutcome.notActive.apiValue, 'not_active');
      expect(() => AccessLinkRevokeOutcome.fromApi('x'), throwsFormatException);
    });
  });
}
