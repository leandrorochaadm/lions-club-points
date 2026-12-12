// Chaves de widget das telas de autenticação.
//
// Convenção do valor: `<contexto>-<elemento>`, minúsculo, com hífen. Ver a doc
// de `core/ui/keys.dart` para o porquê deste arquivo existir.
library;

import 'package:flutter/widgets.dart';

/// Chaves de `LoginPage`.
abstract final class LoginKeys {
  static const Key username = Key('login-username');
  static const Key password = Key('login-password');
  static const Key togglePassword = Key('login-toggle-password');
  static const Key version = Key('login-version');
  static const Key membershipRequest = Key('login-membership-request');
  static const Key demo = Key('login-demo');
}

/// Chaves de `ChangePasswordPage`.
abstract final class ChangePasswordKeys {
  static const Key password = Key('change-password-password');
  static const Key confirmation = Key('change-password-confirmation');
  static const Key togglePassword = Key('change-password-toggle');
  static const Key toggleConfirmation = Key('change-password-toggle-confirmation');
}
