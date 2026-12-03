import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/member_access/data/models/member_access_model.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';

void main() {
  group('MemberAccessModel own access', () {
    final createdAt = DateTime.utc(2026, 12, 3, 23);

    // REQ-001: João reads his own access with member, name, Club, slug and WhatsApp
    test('should map club_name, club_slug and member_name', () {
      final model = MemberAccessModel.fromJson(const {
        'id': 'a1',
        'club_id': 'club-modelo',
        'club_name': 'Lions Clube Modelo',
        'club_slug': 'modelo',
        'member_id': 'm1',
        'member_name': 'João Silva',
        'whatsapp': '69999990001',
        'created_at': '2026-12-03T23:00:00.000Z',
      });

      expect(
        model.toEntity(),
        MemberAccess(
          id: 'a1',
          clubId: 'club-modelo',
          memberId: 'm1',
          whatsApp: '69999990001',
          createdAt: createdAt,
          clubName: 'Lions Clube Modelo',
          clubSlug: 'modelo',
          memberName: 'João Silva',
        ),
      );
    });

    // REQ-001: two accesses are equal only when Club name, slug and member name are equal too
    test('should differ when club name, slug or member name differ', () {
      MemberAccessModel build({
        String clubName = 'Lions Clube Modelo',
        String clubSlug = 'modelo',
        String memberName = 'João Silva',
      }) => MemberAccessModel(
        id: 'a1',
        clubId: 'club-modelo',
        memberId: 'm1',
        whatsApp: '69999990001',
        createdAt: createdAt,
        clubName: clubName,
        clubSlug: clubSlug,
        memberName: memberName,
      );

      expect(build(), build());
      expect(build().hashCode, build().hashCode);
      expect(build(clubName: 'Lions Clube Vizinho'), isNot(build()));
      expect(build(clubSlug: 'vizinho'), isNot(build()));
      expect(build(memberName: 'Bruno Melo'), isNot(build()));
    });
  });
}
