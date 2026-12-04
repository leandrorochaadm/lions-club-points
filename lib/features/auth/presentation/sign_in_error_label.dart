import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/auth/domain/sign_in_error.dart';

extension SignInErrorLabel on SignInError {
  String get label => switch (this) {
    SignInError.whatsAppWithoutAreaCode => S.signInWhatsAppWithoutAreaCode,
    SignInError.passwordMissing => S.signInPasswordMissing,
    SignInError.credentialsRejected => S.signInRejected,
  };
}
