import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:pocketbase/pocketbase.dart';

RecordModel _record(String collection, Map<String, dynamic> data) => RecordModel({
  'collectionId': 'pbc_$collection',
  'collectionName': collection,
  'created': '2027-01-01 10:00:00.000Z',
  'updated': '2027-01-01 10:00:00.000Z',
  ...data,
});

void main() {
  group('ClubModel.fromRecord', () {
    final data = {
      'id': 'c1',
      'name': 'Lions A',
      'city': 'Ji-Paraná',
      'state': 'RO',
      'division': 'A',
      'district': 'LD-4',
      'cnpj': '12345678000195',
      'address': 'Rua 1',
      'president_name': 'Ana',
      'president_whatsapp': '69999990000',
      'secretary_name': 'Bia',
      'secretary_whatsapp': '69999991111',
      'slug': 'lions-a',
      'blocked_at': '',
    };

    test('maps every field', () {
      final club = ClubModel.fromRecord(_record('club', data));

      expect(club.id, 'c1');
      expect(club.name, 'Lions A');
      expect(club.city, 'Ji-Paraná');
      expect(club.state, 'RO');
      expect(club.division, 'A');
      expect(club.district, 'LD-4');
      expect(club.cnpj, '12345678000195');
      expect(club.address, 'Rua 1');
      expect(club.presidentName, 'Ana');
      expect(club.presidentWhatsapp, '69999990000');
      expect(club.secretaryName, 'Bia');
      expect(club.secretaryWhatsapp, '69999991111');
      expect(club.slug, 'lions-a');
      expect(club.toEntity().isBlocked, isFalse);
    });

    test('reads a blocked_at with a space', () {
      final club = ClubModel.fromRecord(_record('club', {...data, 'blocked_at': '2026-08-01 10:00:00.000Z'}));

      expect(club.blockedAt, DateTime.utc(2026, 8, 1, 10));
    });
  });

  group('YearStatusModel.fromRecord', () {
    test('closed and not reopened', () {
      final status = YearStatusModel.fromRecord(
        _record('lions_year_status', {'closed_at': '2027-06-30 23:59:00.000Z', 'reopened_at': ''}),
      );

      expect(status.closedAt, DateTime.utc(2027, 6, 30, 23, 59));
      expect(status.reopenedAt, isNull);
    });

    test('both empty', () {
      final status = YearStatusModel.fromRecord(_record('lions_year_status', {'closed_at': '', 'reopened_at': ''}));

      expect(status.closedAt, isNull);
      expect(status.reopenedAt, isNull);
    });
  });

  test('PartnerInviteModel.fromRecord builds the code from the id', () {
    final model = PartnerInviteModel.fromRecord(
      _record('club_invite', {
        'id': 'ab23cd',
        'role': 'secretary',
        'expires_at': '2027-07-10 00:00:00.000Z',
        'claimed_at': '',
      }),
    );
    final invite = model.toEntity();

    expect(model.code, 'LIONS-AB23CD');
    expect(invite.role, ClubRole.secretary);
    expect(invite.isPending(DateTime.utc(2027, 7, 9)), isTrue);
    expect(invite.isPending(DateTime.utc(2027, 7, 11)), isFalse);
  });
}
