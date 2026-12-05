import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/gamification/data/models/board_contact_model.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact.dart';

BoardContactModel _model({
  String memberId = 'pedro',
  String fullName = 'Pedro Lima',
  String role = 'president',
  String whatsApp = '69955594001',
}) => BoardContactModel(memberId: memberId, fullName: fullName, role: role, whatsApp: whatsApp);

void main() {
  group('BoardContactModel', () {
    // REQ-087: João, of the same club, taps "Falar com a Diretoria": the WhatsApp of the president
    test('should build the contact of the president from a club_board_contacts row', () {
      final contact = BoardContactModel.fromJson(const {
        'member_id': 'pedro',
        'full_name': 'Pedro Lima',
        'role': 'president',
        'whatsapp': '69955594001',
      }).toEntity();

      expect(
        contact,
        const BoardContact(
          memberId: 'pedro',
          fullName: 'Pedro Lima',
          role: ClubRole.president,
          whatsApp: '69955594001',
        ),
      );
    });

    // REQ-087: João, of the same club, taps "Falar com a Diretoria": the WhatsApp of the secretary
    test('should build the contact of the secretary', () {
      final contact = BoardContactModel.fromJson(const {
        'member_id': 'marta',
        'full_name': 'Marta Costa',
        'role': 'secretary',
        'whatsapp': '69955594002',
      }).toEntity();

      expect(contact.role, ClubRole.secretary);
      expect(contact.whatsApp, '69955594002');
    });

    test('should be equal by value', () {
      expect(_model(), _model());
      expect(_model().hashCode, _model().hashCode);
      expect(_model(memberId: 'marta'), isNot(_model()));
      expect(_model(fullName: 'Marta Costa'), isNot(_model()));
      expect(_model(role: 'secretary'), isNot(_model()));
      expect(_model(whatsApp: '69955594002'), isNot(_model()));
    });
  });
}
