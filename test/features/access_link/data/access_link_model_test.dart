import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/access_link/data/models/access_link_model.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';

void main() {
  const row = <String, dynamic>{
    'id': 'l1',
    'club_id': 'club-modelo',
    'member_id': 'm-joao',
    'created_at': '2026-12-03T13:00:00.000Z',
    'used_at': null,
    'used_whatsapp': null,
    'revoked_at': null,
  };

  group('AccessLinkModel', () {
    // REQ-047: the row of a new link of João is read as a link without use or cancellation
    test('should read a row into an AccessLink', () {
      expect(
        AccessLinkModel.fromJson(row).toEntity(),
        AccessLink(id: 'l1', clubId: 'club-modelo', memberId: 'm-joao', createdAt: DateTime.utc(2026, 12, 3, 13)),
      );
    });

    // REQ-047: a row with use and cancellation keeps all seven fields
    test('should read the use and the cancellation of a row', () {
      final link = AccessLinkModel.fromJson({
        ...row,
        'used_at': '2026-12-03T18:00:00.000Z',
        'used_whatsapp': '69999990001',
        'revoked_at': '2026-12-03T19:00:00.000Z',
      }).toEntity();

      expect(
        link,
        AccessLink(
          id: 'l1',
          clubId: 'club-modelo',
          memberId: 'm-joao',
          createdAt: DateTime.utc(2026, 12, 3, 13),
          usedAt: DateTime.utc(2026, 12, 3, 18),
          usedWhatsApp: '69999990001',
          revokedAt: DateTime.utc(2026, 12, 3, 19),
        ),
      );
    });

    // REQ-047: the token that comes with a new link is not part of the model
    test('should ignore the token of the row', () {
      expect(AccessLinkModel.fromJson(const {...row, 'token': 'tok-joao'}), AccessLinkModel.fromJson(row));
    });

    // REQ-047: two models with the same fields are the same
    test('should be equal when the fields are the same', () {
      expect(AccessLinkModel.fromJson(row), AccessLinkModel.fromJson(row));
      expect(AccessLinkModel.fromJson(row).hashCode, AccessLinkModel.fromJson(row).hashCode);
    });

    // REQ-047: changing any field makes a different model
    test('should differ when any field changes', () {
      const changes = {
        'id': 'l2',
        'club_id': 'club-vizinho',
        'member_id': 'm-bruno',
        'created_at': '2026-12-03T14:00:00.000Z',
        'used_at': '2026-12-03T18:00:00.000Z',
        'used_whatsapp': '69999990001',
        'revoked_at': '2026-12-03T19:00:00.000Z',
      };

      for (final MapEntry(:key, :value) in changes.entries) {
        expect(AccessLinkModel.fromJson({...row, key: value}), isNot(AccessLinkModel.fromJson(row)), reason: key);
      }
    });
  });
}
