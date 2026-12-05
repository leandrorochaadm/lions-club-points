import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/utils/phone_call.dart';

void main() {
  group('PhoneCall.uriFor', () {
    // REQ-068: Carlos has an Access with (69) 99999-0004: "Ligar" opens the call to that number
    test('should open the call to the number with the Brazil code', () {
      final uri = PhoneCall.uriFor('69999990004');

      expect(uri.toString(), 'tel:+5569999990004');
    });

    test('should keep only the digits of a masked number', () {
      final uri = PhoneCall.uriFor('(69) 99999-0004');

      expect(uri.toString(), 'tel:+5569999990004');
    });
  });
}
