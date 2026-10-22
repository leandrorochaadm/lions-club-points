import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';

const _me = 'user-a';
final _now = DateTime.utc(2026, 10, 21, 12);

ClubInvite _invite({
  InviteKind kind = InviteKind.partner,
  ClubRole? role = ClubRole.secretary,
  String? clubId = 'c1',
  String? clubName = 'Lions Clube X',
  DateTime? expiresAt,
  DateTime? revokedAt,
  DateTime? claimedAt,
  String? claimedBy,
}) => ClubInvite(
  code: 'LIONS-AB23CD',
  kind: kind,
  role: role,
  clubId: clubId,
  clubName: clubName,
  expiresAt: expiresAt,
  revokedAt: revokedAt,
  claimedAt: claimedAt,
  claimedBy: claimedBy,
  createdAt: DateTime.utc(2026, 10, 1),
);

InvitePreview _from(ClubInvite? invite, {String? user = _me}) =>
    InvitePreview.from(invite, currentUserId: user, now: _now);

void _expectRefusal(InvitePreview preview, InviteStatus status) {
  expect(preview.status, status);
  expect(preview.kind, InviteKind.whenMissing);
  expect(preview.role, isNull);
  expect(preview.clubId, isNull);
  expect(preview.clubName, isNull);
}

void main() {
  test('convite no prazo e livre é válido e traz o clube', () {
    final preview = _from(_invite(expiresAt: _now.add(const Duration(days: 1))));
    expect(preview.status, InviteStatus.valid);
    expect(preview.kind, InviteKind.partner);
    expect(preview.role, ClubRole.secretary);
    expect(preview.clubId, 'c1');
    expect(preview.clubName, 'Lions Clube X');
  });

  test('convite inexistente é desconhecido', () {
    _expectRefusal(_from(null), InviteStatus.unknown);
  });

  test('revogado é desconhecido mesmo vencido ou usado', () {
    final invite = _invite(
      revokedAt: _now,
      expiresAt: _now.subtract(const Duration(days: 1)),
      claimedAt: _now,
      claimedBy: _me,
    );
    _expectRefusal(_from(invite), InviteStatus.unknown);
  });

  test('reivindicado por mim permite retomar', () {
    final preview = _from(_invite(claimedAt: _now, claimedBy: _me));
    expect(preview.status, InviteStatus.claimedByMe);
    expect(preview.clubId, 'c1');
    expect(preview.clubName, 'Lions Clube X');
    expect(preview.role, ClubRole.secretary);
  });

  test('reivindicado por outro é já usado e não mostra o clube', () {
    _expectRefusal(_from(_invite(claimedAt: _now, claimedBy: 'user-b')), InviteStatus.claimed);
  });

  test('sem login nunca é o dono do convite', () {
    _expectRefusal(_from(_invite(claimedAt: _now, claimedBy: _me), user: null), InviteStatus.claimed);
  });

  test('claimedBy nulo não vira meu', () {
    _expectRefusal(_from(_invite(claimedAt: _now), user: null), InviteStatus.claimed);
    _expectRefusal(_from(_invite(claimedAt: _now)), InviteStatus.claimed);
  });

  test('reivindicado vem antes do vencimento', () {
    final invite = _invite(
      claimedAt: _now,
      claimedBy: _me,
      expiresAt: _now.subtract(const Duration(days: 1)),
    );
    expect(_from(invite).status, InviteStatus.claimedByMe);
  });

  test('vence no instante exato', () {
    _expectRefusal(_from(_invite(expiresAt: _now)), InviteStatus.expired);
  });

  test('um milissegundo antes do prazo ainda vale', () {
    final invite = _invite(expiresAt: _now.add(const Duration(milliseconds: 1)));
    expect(_from(invite).status, InviteStatus.valid);
  });

  test('vencido não mostra o clube', () {
    _expectRefusal(_from(_invite(expiresAt: _now.subtract(const Duration(days: 1)))), InviteStatus.expired);
  });

  test('sem prazo não vence', () {
    expect(_from(_invite()).status, InviteStatus.valid);
  });

  test('prazo compara instante, não fuso', () {
    final localNow = _now.toLocal();
    final preview = InvitePreview.from(
      _invite(expiresAt: _now),
      currentUserId: _me,
      now: localNow,
    );
    expect(preview.status, InviteStatus.expired);
  });

  test('fundador válido pergunta o cargo', () {
    final preview = _from(_invite(kind: InviteKind.founder, role: null, clubId: null, clubName: null));
    expect(preview.status, InviteStatus.valid);
    expect(preview.role, isNull);
    expect(preview.choosesOwnRole, isTrue);
  });

  test('fundador sem clube precisa cadastrar', () {
    final preview = _from(
      _invite(
        kind: InviteKind.founder,
        clubId: null,
        clubName: null,
        claimedAt: _now,
        claimedBy: _me,
      ),
    );
    expect(preview.status, InviteStatus.claimedByMe);
    expect(preview.needsClub, isTrue);
  });
}
