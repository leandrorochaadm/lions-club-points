import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';

void main() {
  group('Routes.toAccessLink', () {
    // REQ-047: the link of João is a public address that the board can copy or send
    test('should build the public access link address', () {
      expect(
        Routes.toAccessLink('https://lions-points.tektonsoftware.com.br', 'tok-joao'),
        'https://lions-points.tektonsoftware.com.br/acesso?link=tok-joao',
      );
    });
  });
}
