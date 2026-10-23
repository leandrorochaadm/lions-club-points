import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';

ClubInvite _invite({InviteKind kind = InviteKind.founder, String? clubId, DateTime? revokedAt}) => ClubInvite(
  code: 'LIONS-AB23CD',
  kind: kind,
  clubId: clubId,
  revokedAt: revokedAt,
  createdAt: DateTime.utc(2027),
);

void main() {
  group('FounderInvite.from', () {
    test('founder invite without club is pending', () {
      expect(FounderInvite.from([_invite()]).pending, isTrue);
    });

    test('empty list is not pending', () {
      expect(FounderInvite.from(const []).pending, isFalse);
    });

    test('founder invite with club is not pending', () {
      expect(FounderInvite.from([_invite(clubId: 'c1')]).pending, isFalse);
    });

    test('revoked founder invite is not pending', () {
      expect(FounderInvite.from([_invite(revokedAt: DateTime.utc(2027))]).pending, isFalse);
    });

    test('partner invite is not pending', () {
      expect(FounderInvite.from([_invite(kind: InviteKind.partner)]).pending, isFalse);
    });
  });
}
