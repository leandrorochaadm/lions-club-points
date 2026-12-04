import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/build_access_link_message.dart';

void main() {
  group('BuildAccessLinkMessage', () {
    test('should build the message with first name, club and link alone on the last line', () {
      final message = const BuildAccessLinkMessage()(
        memberName: '  João   Silva ',
        clubName: 'Lions Clube de Ji-Paraná',
        link: 'https://x/acesso?link=tok-joao',
      );

      expect(
        message,
        'João, a diretoria do Lions Clube de Ji-Paraná gerou o seu link de acesso.\n'
        '\n'
        'Abra este endereço no celular e crie a sua senha:\n'
        'https://x/acesso?link=tok-joao',
      );
      expect(message.split('\n').last, 'https://x/acesso?link=tok-joao');
    });
  });
}
