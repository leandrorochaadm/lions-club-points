import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_acceptance_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

final _invite = ClubInvite(
  code: 'LIONS-AB23CD',
  kind: InviteKind.partner,
  createdAt: DateTime.utc(2026, 10, 1),
);

const _access = ClubAccess(
  id: 'a1',
  clubId: 'c1',
  role: ClubRole.secretary,
  memberId: 'm1',
  memberName: 'Ana Lima',
  authUserId: 'u1',
);
const _member = Member(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Lima');
const _term = Term(clubId: 'c1', year: LionsYear(2026), role: ClubRole.secretary, memberId: 'm1');
const _club = Club(
  id: 'c1',
  name: 'Lions Clube X',
  city: 'Ji-Paraná',
  state: 'RO',
  division: '1',
  district: 'LD-6',
  cnpj: '00000000000000',
  address: 'Rua A',
  presidentName: 'Ana Lima',
  presidentWhatsApp: '69999999999',
  secretaryName: 'Beto',
  secretaryWhatsApp: '69988888888',
  slug: 'x-7k2m',
);

void main() {
  test('aceite de fundador leva só o convite', () {
    final plan = InviteAcceptancePlan(claimed: _invite);
    expect(plan.isFounder, isTrue);
  });

  test('aceite de parceiro leva acesso, associado, mandato e clube', () {
    final plan = InviteAcceptancePlan(
      claimed: _invite,
      access: _access,
      member: _member,
      term: _term,
      clubOfficerUpdate: _club,
    );
    expect(plan.isFounder, isFalse);
  });

  test('aceite misturado é recusado', () {
    expect(
      () => InviteAcceptancePlan(claimed: _invite, access: _access),
      throwsA(isA<AssertionError>()),
    );
  });
}
