import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_error.dart';
import 'package:lions_club_points/features/membership_request/presentation/membership_request_error_label.dart';

void main() {
  group('MembershipRequestErrorLabel', () {
    // REQ-010: password "abcdefg" with 7 characters: notice "A senha precisa ter pelo menos 8 caracteres."
    test('should explain the short password', () {
      expect(MembershipRequestError.passwordTooShort.label, 'A senha precisa ter pelo menos 8 caracteres.');
    });

    // REQ-010: password "abcdefgh" and repeated password "abcdefgx": notice "As senhas não são iguais."
    test('should explain the different passwords', () {
      expect(MembershipRequestError.passwordMismatch.label, 'As senhas não são iguais.');
    });

    // REQ-010: name "João" without a surname: 1 notice asking for name and surname
    test('should ask for name and surname', () {
      expect(MembershipRequestError.fullNameMissing.label, 'Informe o nome e o sobrenome.');
    });
  });
}
