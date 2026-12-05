import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact.dart';

BoardContact _contact({
  String memberId = 'pedro',
  String fullName = 'Pedro Lima',
  ClubRole role = ClubRole.president,
  String whatsApp = '69955594001',
}) => BoardContact(memberId: memberId, fullName: fullName, role: role, whatsApp: whatsApp);

void main() {
  group('BoardContact', () {
    // REQ-087: João, of the same club, taps "Falar com a Diretoria": the WhatsApp of the president
    test('should keep the member, name, role and WhatsApp of the board', () {
      final contact = _contact();

      expect(contact.memberId, 'pedro');
      expect(contact.fullName, 'Pedro Lima');
      expect(contact.role, ClubRole.president);
      expect(contact.whatsApp, '69955594001');
    });

    test('should be equal by value', () {
      expect(_contact(), _contact());
      expect(_contact().hashCode, _contact().hashCode);
    });

    test('should differ when any field differs', () {
      expect(_contact(memberId: 'marta'), isNot(_contact()));
      expect(_contact(fullName: 'Marta Costa'), isNot(_contact()));
      expect(_contact(role: ClubRole.secretary), isNot(_contact()));
      expect(_contact(whatsApp: '69955594002'), isNot(_contact()));
    });
  });
}
