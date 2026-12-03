import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_outcome.dart';

void main() {
  group('MembershipRequestOutcome WhatsApp in use', () {
    // REQ-012: Maria asks to sign up with (69) 99999-0001, which belongs to João's access: the answer is whatsapp_in_use
    test('should read whatsapp_in_use', () {
      expect(MembershipRequestOutcome.fromApi('whatsapp_in_use'), MembershipRequestOutcome.whatsAppInUse);
      expect(MembershipRequestOutcome.whatsAppInUse.apiValue, 'whatsapp_in_use');
    });
  });
}
