import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/features/club/data/models/club_registration_bodies.dart';

import 'registration_plan_fixture.dart';

void main() {
  final plan = registrationPlan();

  test('club body carries the founder invite and no blocked_at', () {
    final body = ClubRegistrationBodies.club(plan.club, founderInviteRecordId: 'ab23cd');

    expect(body[PbFields.id], 'club1');
    expect(body[PbFields.cnpj], '12345678000190');
    expect(body[PbFields.presidentName], 'Carlos Souza');
    expect(body[PbFields.founderInvite], 'ab23cd');
    expect(body.containsKey('blocked_at'), isFalse);
  });

  test('term body has no id', () {
    final body = ClubRegistrationBodies.term(plan.term);

    expect(body[PbFields.club], 'club1');
    expect(body[PbFields.lionsYear], 2026);
    expect(body[PbFields.role], 'president');
    expect(body[PbFields.member], 'mem1');
    expect(body.containsKey(PbFields.id), isFalse);
  });

  test('activity type body keeps the planned id', () {
    final body = ClubRegistrationBodies.activityType(plan.defaultTypes.first);

    expect(body[PbFields.id], 'ty1');
    expect(body[PbFields.club], 'club1');
    expect(body[PbFields.name], 'Reunião');
  });

  test('partner invite body has no claim or revocation', () {
    final body = ClubRegistrationBodies.partnerInvite(plan.partnerInvite, createdBy: 'u1');

    expect(body[PbFields.id], 'xy45zw');
    expect(body[PbFields.kind], 'partner');
    expect(body[PbFields.role], 'secretary');
    expect(body[PbFields.club], 'club1');
    expect(body[PbFields.createdBy], 'u1');
    expect(body[PbFields.expiresAt], isA<String>());
    expect(body.containsKey('claimed_by'), isFalse);
    expect(body.containsKey('claimed_at'), isFalse);
    expect(body.containsKey('revoked_at'), isFalse);
  });

  test('partner invite without a role is a malformed plan', () {
    final bad = plan.partnerInvite.copyWith(role: null);

    expect(() => ClubRegistrationBodies.partnerInvite(bad, createdBy: 'u1'), throwsArgumentError);
  });

  test('partner invite without an expiry is a malformed plan', () {
    final bad = plan.partnerInvite.copyWith(expiresAt: null);

    expect(() => ClubRegistrationBodies.partnerInvite(bad, createdBy: 'u1'), throwsArgumentError);
  });
}
