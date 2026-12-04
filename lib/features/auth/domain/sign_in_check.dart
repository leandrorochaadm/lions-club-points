import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/auth/domain/sign_in_error.dart';

/// What the sign-in screen refuses before and after calling the server.
abstract final class SignInCheck {
  static const int minWhatsAppDigits = 10; // REQ-004: DDD + 8 digits (landline)
  static const int maxWhatsAppDigits = 11; // REQ-004: DDD + 9 digits (mobile)

  // REQ-004: [digits] holds digits only.
  static SignInError? whatsApp(String digits) => digits.length < minWhatsAppDigits || digits.length > maxWhatsAppDigits
      ? SignInError.whatsAppWithoutAreaCode
      : null;

  // REQ-004: no minimum length, older accounts may have shorter passwords.
  static SignInError? password(String password) => password.isEmpty ? SignInError.passwordMissing : null;

  // REQ-004: only a refused credential gets its own notice.
  static SignInError? rejection(Object? error) => error is AuthFailure ? SignInError.credentialsRejected : null;
}
