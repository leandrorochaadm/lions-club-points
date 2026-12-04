import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';

void main() {
  AccessLink link({String id = 'l1'}) =>
      AccessLink(id: id, clubId: 'club-modelo', memberId: 'm-joao', createdAt: DateTime.utc(2026, 12, 3, 13));

  group('AccessLink', () {
    // REQ-047: two access links with the same fields are the same link
    test('should be equal when the fields are the same', () {
      expect(link(), link());
      expect(link().hashCode, link().hashCode);
    });

    // REQ-047: changing any field makes a different access link
    test('should differ when any field changes', () {
      final base = link();
      final others = [
        base.copyWith(id: 'l2'),
        base.copyWith(clubId: 'club-vizinho'),
        base.copyWith(memberId: 'm-bruno'),
        base.copyWith(createdAt: DateTime.utc(2026, 12, 3, 14)),
        base.copyWith(usedAt: DateTime.utc(2026, 12, 3, 15)),
        base.copyWith(usedWhatsApp: '69999990001'),
        base.copyWith(revokedAt: DateTime.utc(2026, 12, 3, 16)),
      ];

      for (final other in others) {
        expect(other, isNot(base));
      }
    });
  });

  group('IssuedAccessLink', () {
    // REQ-047: the issued link is compared by the link and the token
    test('should be equal when the link and the token are the same', () {
      final issued = IssuedAccessLink(link: link(), token: 'tok-joao');

      expect(issued, IssuedAccessLink(link: link(), token: 'tok-joao'));
      expect(issued.hashCode, IssuedAccessLink(link: link(), token: 'tok-joao').hashCode);
      expect(issued, isNot(IssuedAccessLink(link: link(), token: 'tok-other')));
      expect(
        issued,
        isNot(
          IssuedAccessLink(
            link: link(id: 'l2'),
            token: 'tok-joao',
          ),
        ),
      );
    });
  });
}
