import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/utils/whatsapp_chat.dart';

void main() {
  group('WhatsAppChat.uriFor', () {
    // REQ-068: Carlos has an Access with (69) 99999-0004: "WhatsApp" opens the chat with that number
    test('should open the chat with the number and the Brazil code', () {
      final uri = WhatsAppChat.uriFor('69999990004');

      expect(uri.toString(), 'https://wa.me/5569999990004');
    });

    test('should keep only the digits of a masked number', () {
      final uri = WhatsAppChat.uriFor('(69) 99999-0004');

      expect(uri.toString(), 'https://wa.me/5569999990004');
    });
  });
}
