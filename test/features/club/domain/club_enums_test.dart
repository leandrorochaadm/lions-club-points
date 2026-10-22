import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';

void main() {
  group('ClubRole', () {
    test('fromApi reads known values', () {
      expect(ClubRole.fromApi('president'), ClubRole.president);
      expect(ClubRole.fromApi('secretary'), ClubRole.secretary);
      expect(ClubRole.president.apiValue, 'president');
      expect(ClubRole.secretary.apiValue, 'secretary');
    });

    test('round trip for every value', () {
      for (final role in ClubRole.values) {
        expect(ClubRole.fromApi(role.apiValue), role);
      }
    });

    test('unknown or empty value throws', () {
      expect(() => ClubRole.fromApi('tesoureiro'), throwsArgumentError);
      expect(() => ClubRole.fromApi(''), throwsArgumentError);
    });
  });

  group('InviteKind', () {
    test('fromApi reads known values', () {
      expect(InviteKind.fromApi('founder'), InviteKind.founder);
      expect(InviteKind.fromApi('partner'), InviteKind.partner);
      expect(InviteKind.founder.apiValue, 'founder');
      expect(InviteKind.partner.apiValue, 'partner');
    });

    test('round trip for every value', () {
      for (final kind in InviteKind.values) {
        expect(InviteKind.fromApi(kind.apiValue), kind);
      }
    });

    test('unknown or empty value throws', () {
      expect(() => InviteKind.fromApi('outro'), throwsArgumentError);
      expect(() => InviteKind.fromApi(''), throwsArgumentError);
    });

    test('whenMissing is partner', () {
      expect(InviteKind.whenMissing, InviteKind.partner);
    });
  });

  group('invite models', () {
    test('preview with unknown kind throws', () {
      final model = InvitePreviewModel.fromJson({'status': 'valid', 'kind': 'outro'});
      expect(model.toEntity, throwsArgumentError);
    });

    test('preview without kind uses whenMissing', () {
      final model = InvitePreviewModel.fromJson({'status': 'valid'});
      expect(model.toEntity().kind, InviteKind.whenMissing);
    });

    test('partner invite with unknown role throws', () {
      final model = PartnerInviteModel.fromJson({'code': 'X', 'role': 'tesoureiro'});
      expect(model.toEntity, throwsArgumentError);
    });
  });
}
