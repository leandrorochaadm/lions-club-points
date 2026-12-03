import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/member_access/data/models/member_access_model.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';

void main() {
  group('MemberAccessModel', () {
    final createdAt = DateTime.utc(2026, 12, 3, 23);

    // REQ-037: a member_access row becomes the access of the member, with Club and WhatsApp
    test('should map a row to MemberAccess', () {
      final model = MemberAccessModel.fromJson(const {
        'id': 'a1',
        'club_id': 'club-modelo',
        'member_id': 'm1',
        'auth_user_id': 'u1',
        'whatsapp': '69999990001',
        'created_at': '2026-12-03T23:00:00.000Z',
      });

      expect(
        model.toEntity(),
        MemberAccess(id: 'a1', clubId: 'club-modelo', memberId: 'm1', whatsApp: '69999990001', createdAt: createdAt),
      );
    });

    // REQ-037: two models with the same fields are the same access
    test('should compare by value', () {
      MemberAccessModel build({
        String id = 'a1',
        String clubId = 'club-modelo',
        String memberId = 'm1',
        String whatsApp = '69999990001',
        DateTime? created,
      }) => MemberAccessModel(
        id: id,
        clubId: clubId,
        memberId: memberId,
        whatsApp: whatsApp,
        createdAt: created ?? createdAt,
      );

      expect(build(), build());
      expect(build().hashCode, build().hashCode);
      expect(build(id: 'a2'), isNot(build()));
      expect(build(clubId: 'club-vizinho'), isNot(build()));
      expect(build(memberId: 'm2'), isNot(build()));
      expect(build(whatsApp: '69999990004'), isNot(build()));
      expect(build(created: DateTime.utc(2026, 12, 4)), isNot(build()));
    });
  });
}
