import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/utils/whatsapp_share.dart';

void main() {
  group('WhatsAppShare.uriFor', () {
    test('should put the text in the wa.me address', () {
      const text = 'João, abra este endereço:\nhttps://x/acesso?link=tok-joao&a=1';

      final uri = WhatsAppShare.uriFor(text);

      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/');
      expect(uri.queryParameters, {'text': text});
      expect(Uri.parse(uri.toString()).queryParameters['text'], text);
    });
  });
}
