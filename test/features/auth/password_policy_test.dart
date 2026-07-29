import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/auth/domain/password_policy.dart';

const _login = '69999990002';

void main() {
  group('a senha nova não pode ser o WhatsApp', () {
    test('recusa o próprio número', () {
      // É o caso que a troca obrigatória existe para impedir: sem isto, a
      // pessoa "troca" a senha por ela mesma e nada muda.
      expect(
        PasswordPolicy.validate(_login, login: _login),
        'Escolha uma senha diferente do seu WhatsApp.',
      );
    });

    test('recusa o número com máscara, que é o mesmo segredo', () {
      expect(
        PasswordPolicy.validate('(69) 99999-0002', login: _login),
        isNotNull,
      );
    });

    test('recusa o número ao contrário', () {
      expect(PasswordPolicy.validate('20009999996', login: _login), isNotNull);
    });

    test('recusa o número com algo colado', () {
      expect(PasswordPolicy.validate('a69999990002', login: _login), isNotNull);
    });
  });

  group('exigências básicas', () {
    test('recusa senha curta demais', () {
      expect(PasswordPolicy.validate('123', login: _login), contains('6'));
    });

    test('recusa senha vazia', () {
      expect(PasswordPolicy.validate('', login: _login), isNotNull);
    });

    test('recusa o mesmo caractere repetido', () {
      expect(PasswordPolicy.validate('999999', login: _login), isNotNull);
    });

    test('recusa sequência', () {
      expect(PasswordPolicy.validate('123456', login: _login), isNotNull);
      expect(PasswordPolicy.validate('654321', login: _login), isNotNull);
    });
  });

  group('senhas que servem', () {
    test('aceita uma senha comum de seis caracteres', () {
      expect(PasswordPolicy.validate('lions26', login: _login), isNull);
    });

    test('aceita números que não são o telefone nem sequência', () {
      expect(PasswordPolicy.validate('481902', login: _login), isNull);
    });

    test('aceita senha longa com acento e espaço', () {
      // O público é de idade avançada: frase é mais fácil de lembrar que
      // símbolo, e não há motivo para proibir.
      expect(
        PasswordPolicy.validate('cachorro do joão', login: _login),
        isNull,
      );
    });
  });

  group('confirmação', () {
    test('as duas digitações precisam bater', () {
      expect(PasswordPolicy.confirm('lions26', 'lions26'), isNull);
      expect(PasswordPolicy.confirm('lions26', 'lions25'), isNotNull);
    });
  });
}
