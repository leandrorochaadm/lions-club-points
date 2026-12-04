import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/auth/domain/sign_in_check.dart';
import 'package:lions_club_points/features/auth/domain/sign_in_error.dart';

void main() {
  group('SignInCheck.whatsApp', () {
    test('should accept a WhatsApp with 11 digits', () {
      expect(SignInCheck.whatsApp('69999990001'), isNull);
    });

    test('should accept a WhatsApp with 10 digits', () {
      expect(SignInCheck.whatsApp('6933330001'), isNull);
    });

    // REQ-004: WhatsApp 99999-0001, without area code: 0 sign-ins, area code notice
    test('should reject a WhatsApp without area code when it has 9 digits', () {
      expect(SignInCheck.whatsApp('999990001'), SignInError.whatsAppWithoutAreaCode);
    });

    test('should reject a WhatsApp when it is empty or has more than 11 digits', () {
      expect(SignInCheck.whatsApp(''), SignInError.whatsAppWithoutAreaCode);
      expect(SignInCheck.whatsApp('556999999000'), SignInError.whatsAppWithoutAreaCode);
    });
  });

  group('SignInCheck.password', () {
    test('should reject an empty password', () {
      expect(SignInCheck.password(''), SignInError.passwordMissing);
    });

    test('should accept any non empty password', () {
      expect(SignInCheck.password('abc'), isNull);
      expect(SignInCheck.password(' '), isNull);
    });
  });

  group('SignInCheck.rejection', () {
    test('should map only AuthFailure to credentialsRejected', () {
      expect(SignInCheck.rejection(const AuthFailure()), SignInError.credentialsRejected);
      expect(SignInCheck.rejection(const NetworkFailure()), isNull);
      expect(SignInCheck.rejection(const UnexpectedFailure()), isNull);
      expect(SignInCheck.rejection(null), isNull);
    });
  });
}
