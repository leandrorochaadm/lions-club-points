import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/membership_request/data/models/membership_request_model.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';

void main() {
  group('MembershipRequestModel club name', () {
    const row = {
      'id': 'r1',
      'club_id': 'club-modelo',
      'full_name': 'Carlos Pereira',
      'whatsapp': '69999990004',
      'status': 'pending',
      'created_at': '2026-12-03T23:00:00.000Z',
      'decided_at': null,
    };

    // REQ-037: the row of the board list carries the Club name
    test('should read club_name into the entity', () {
      final model = MembershipRequestModel.fromJson(const {...row, 'club_name': 'Lions Clube Modelo'});

      expect(model.clubName, 'Lions Clube Modelo');
      expect(model.toEntity().clubName, 'Lions Clube Modelo');
    });

    // REQ-037: a row without club_name has no Club name
    test('should keep the club name null when the row has none', () {
      final model = MembershipRequestModel.fromJson(row);

      expect(model.clubName, isNull);
      expect(model.toEntity().clubName, isNull);
    });

    // REQ-037: the Club name is part of the value of the model
    test('should compare the club name by value', () {
      MembershipRequestModel build(String? clubName) => MembershipRequestModel(
        id: 'r1',
        clubId: 'club-modelo',
        fullName: 'Carlos Pereira',
        whatsApp: '69999990004',
        status: MembershipRequestStatus.pending,
        createdAt: DateTime.utc(2026, 12, 3, 23),
        clubName: clubName,
      );

      expect(build('Lions Clube Modelo'), build('Lions Clube Modelo'));
      expect(build('Lions Clube Modelo').hashCode, build('Lions Clube Modelo').hashCode);
      expect(build('Vizinho'), isNot(build('Lions Clube Modelo')));
      expect(build(null), isNot(build('Lions Clube Modelo')));
    });
  });
}
