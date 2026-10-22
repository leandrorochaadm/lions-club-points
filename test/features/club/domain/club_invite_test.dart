import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';

final _now = DateTime.utc(2026, 10, 21, 12);

ClubInvite _invite({DateTime? expiresAt, DateTime? revokedAt, DateTime? claimedAt}) => ClubInvite(
  code: 'LIONS-AB23CD',
  kind: InviteKind.partner,
  expiresAt: expiresAt,
  revokedAt: revokedAt,
  claimedAt: claimedAt,
  createdAt: DateTime.utc(2026, 10, 1),
);

void main() {
  test('estados do convite cru', () {
    expect(_invite(expiresAt: _now).isExpired(_now), isTrue);
    expect(_invite(expiresAt: _now.add(const Duration(milliseconds: 1))).isExpired(_now), isFalse);
    expect(_invite().isExpired(_now), isFalse);
    expect(_invite().isClaimed, isFalse);
    expect(_invite(claimedAt: _now).isClaimed, isTrue);
    expect(_invite().isRevoked, isFalse);
    expect(_invite(revokedAt: _now).isRevoked, isTrue);
    expect(_invite().recordId, 'ab23cd');
  });
}
