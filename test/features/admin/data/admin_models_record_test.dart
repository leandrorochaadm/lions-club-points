import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/admin/data/models/admin_models.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite_status.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:pocketbase/pocketbase.dart';

void main() {
  group('AdminClubModel.fromRecord', () {
    test('blocked_at vazio é ativo', () {
      final model = AdminClubModel.fromRecord(
        RecordModel.fromJson({'id': 'c1', 'name': 'A', 'state': 'RO', 'blocked_at': ''}),
        memberCount: 3,
      );
      expect(model.memberCount, 3);
      expect(model.toEntity().isBlocked, isFalse);
    });

    test('blocked_at preenchido é bloqueado', () {
      final model = AdminClubModel.fromRecord(
        RecordModel.fromJson({'id': 'c1', 'name': 'A', 'state': 'RO', 'blocked_at': '2026-08-01 10:00:00.000Z'}),
        memberCount: 0,
      );
      expect(model.toEntity().isBlocked, isTrue);
    });
  });

  group('AdminAccessModel.fromRecord', () {
    Map<String, dynamic> json({String role = 'president', bool withUser = true}) => {
      'id': 'a1',
      'role': role,
      'member': 'm1',
      'user': 'u9',
      'expand': {
        'member': {'id': 'm1', 'first_name': 'Maria', 'last_name': 'Silva'},
        if (withUser) 'user': {'id': 'u9', 'email': '69999990001@clube.invalid'},
      },
    };

    test('junta nome e recorta o e-mail', () {
      final model = AdminAccessModel.fromRecord(RecordModel.fromJson(json()));
      expect(model.toEntity().role, ClubRole.president);
      expect(model.memberName, 'Maria Silva');
      expect(model.identity, '69999990001');
      expect(model.authUserId, 'u9');
    });

    test('sem expand.user a identidade é nula', () {
      expect(AdminAccessModel.fromRecord(RecordModel.fromJson(json(withUser: false))).identity, isNull);
    });

    test('cargo desconhecido lança ArgumentError na entidade', () {
      final model = AdminAccessModel.fromRecord(RecordModel.fromJson(json(role: 'xpto')));
      expect(model.toEntity, throwsArgumentError);
    });
  });

  group('AdminInviteModel.fromRecord', () {
    final invite = RecordModel.fromJson({
      'id': 'ab23cd',
      'note': '',
      'created': '2026-08-01 10:00:00.000Z',
      'expires_at': '2026-09-01 10:00:00.000Z',
      'claimed_at': '',
      'revoked_at': '',
    });

    test('sem contato e sem clube', () {
      final model = AdminInviteModel.fromRecord(invite);
      final entity = model.toEntity();
      expect(model.code, 'LIONS-AB23CD');
      expect(entity.note, isNull);
      expect(entity.personName, isNull);
      expect(entity.clubId, isNull);
      expect(model.createdAt, DateTime.utc(2026, 8, 1, 10));
      expect(entity.statusAt(DateTime.utc(2026, 8, 2)), AdminInviteStatus.pending);
    });

    test('com contato e clube', () {
      final entity = AdminInviteModel.fromRecord(
        invite,
        contact: RecordModel.fromJson({'id': 'ab23cd', 'first_name': 'Rita', 'last_name': 'Prado'}),
        club: RecordModel.fromJson({'id': 'c9', 'name': 'Lions Clube de Vilhena'}),
      ).toEntity();
      expect(entity.personName, 'Rita Prado');
      expect(entity.clubName, 'Lions Clube de Vilhena');
      expect(entity.statusAt(DateTime.utc(2026, 8, 2)), AdminInviteStatus.founded);
    });
  });
}
