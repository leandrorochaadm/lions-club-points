import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/auth/domain/sign_in_error.dart';

/// What the sign-in screen refuses before and after calling the server.
abstract final class SignInCheck {
  static const int minWhatsAppDigits = 10; // REQ-004: DDD + 8 digits (landline)
  static const int maxWhatsAppDigits = 11; // REQ-004: DDD + 9 digits (mobile)

  static final RegExp _letter = RegExp('[A-Za-z]');
  static final RegExp _nonDigit = RegExp(r'\D');

  // REQ-004: [digits] holds digits only.
  static SignInError? whatsApp(String digits) => digits.length < minWhatsAppDigits || digits.length > maxWhatsAppDigits
      ? SignInError.whatsAppWithoutAreaCode
      : null;

  // REQ-072: a login with any letter is the old username of a board member.
  static bool isUsername(String login) => login.contains(_letter);

  // REQ-072, REQ-004: a username has no area code to check; anything else is a WhatsApp number.
  static SignInError? login(String text) => isUsername(text) ? null : whatsApp(text.replaceAll(_nonDigit, ''));

  // REQ-004: no minimum length, older accounts may have shorter passwords.
  static SignInError? password(String password) => password.isEmpty ? SignInError.passwordMissing : null;

  // REQ-004: only a refused credential gets its own notice.
  static SignInError? rejection(Object? error) => error is AuthFailure ? SignInError.credentialsRejected : null;
}
