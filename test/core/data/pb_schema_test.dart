import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';

void main() {
  final migration = File('pb_migrations/1792540800_init_schema.js').readAsStringSync();

  bool quoted(String value) => migration.contains("'$value'") || migration.contains('"$value"');

  test('every collection constant exists in the migration', () {
    expect(PbCollections.all.toSet(), hasLength(14));
    for (final name in PbCollections.all) {
      expect(quoted(name), isTrue, reason: name);
    }
  });

  test('every app field constant exists in the migration', () {
    const fields = <String>[
      PbFields.mustChangePassword,
      PbFields.sawOfficerNotice,
      PbFields.name,
      PbFields.city,
      PbFields.state,
      PbFields.division,
      PbFields.district,
      PbFields.cnpj,
      PbFields.address,
      PbFields.presidentName,
      PbFields.presidentWhatsapp,
      PbFields.secretaryName,
      PbFields.secretaryWhatsapp,
      PbFields.slug,
      PbFields.blockedAt,
      PbFields.founderInvite,
      PbFields.kind,
      PbFields.role,
      PbFields.club,
      PbFields.clubName,
      PbFields.note,
      PbFields.createdBy,
      PbFields.expiresAt,
      PbFields.revokedAt,
      PbFields.claimedAt,
      PbFields.claimedBy,
      PbFields.invite,
      PbFields.firstName,
      PbFields.lastName,
      PbFields.whatsapp,
      PbFields.active,
      PbFields.member,
      PbFields.user,
      PbFields.lionsYear,
      PbFields.archivedAt,
      PbFields.description,
      PbFields.defaultPoints,
      PbFields.activityType,
      PbFields.activity,
      PbFields.date,
      PbFields.points,
      PbFields.globalCause,
      PbFields.canceledAt,
      PbFields.canceledBy,
      PbFields.closedAt,
      PbFields.closedBy,
      PbFields.reopenedAt,
      PbFields.pointsTable,
      PbFields.years,
      PbFields.status,
      PbFields.scores,
      PbFields.statements,
    ];
    for (final name in fields) {
      expect(quoted(name), isTrue, reason: name);
    }
  });

  test('slug query param is used by the rules', () {
    expect(migration, contains('@request.query.${PbQueryParams.slug}'));
  });
}
