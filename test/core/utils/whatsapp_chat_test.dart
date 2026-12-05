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

    // REQ-086: João picks Carlos and the chat opens with the ready message
    test('should send the ready message in the text parameter', () {
      const message =
          'Oi, Carlos! Aqui é o João Silva. Marquei presença em Reunião ordinária de 05/08 e ela ainda está '
          'esperando aprovação. Quando puder, dá uma olhadinha? Obrigado!';

      final uri = WhatsAppChat.uriFor('(69) 99999-0004', text: message);

      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/5569999990004');
      expect(uri.queryParameters, {'text': message});
      expect(Uri.parse(uri.toString()).queryParameters['text'], message);
    });

    // REQ-068: the chat without a message keeps the plain link
    test('should not add the text parameter without a message', () {
      final uri = WhatsAppChat.uriFor('69999990004', text: null);

      expect(uri.hasQuery, isFalse);
      expect(uri.toString(), 'https://wa.me/5569999990004');
    });
  });
}
