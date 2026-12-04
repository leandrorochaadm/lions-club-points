import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/auth/domain/sign_in_error.dart';
import 'package:lions_club_points/features/auth/presentation/sign_in_error_label.dart';

void main() {
  test('should label each sign in error with the spec text', () {
    expect(
      {for (final error in SignInError.values) error: error.label},
      {
        SignInError.whatsAppWithoutAreaCode: 'Informe o seu WhatsApp com DDD.',
        SignInError.passwordMissing: 'Informe a sua senha.',
        SignInError.credentialsRejected: 'WhatsApp ou senha não conferem. Esqueceu a senha? Fale com a diretoria.',
      },
    );
  });
}
