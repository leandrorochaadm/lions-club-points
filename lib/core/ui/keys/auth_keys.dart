// Chaves de widget das telas de autenticação e da área do administrador.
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
  static const Key signInWithGoogle = Key('login-sign-in-with-google');
  static const Key registerClub = Key('login-register-club');
}

/// Chaves de `ChangePasswordPage`.
abstract final class ChangePasswordKeys {
  static const Key password = Key('change-password-password');
  static const Key confirmation = Key('change-password-confirmation');
  static const Key useGoogle = Key('change-password-use-google');
}

/// Chaves de `AdminPage`.
abstract final class AdminKeys {
  /// Linha de um clube na lista de administração.
  static Key clubRow(String id) => Key('admin-club-row-$id');

  /// Menu de ações (bloquear/reabrir ano) de um clube.
  static Key clubMenu(String id) => Key('admin-club-menu-$id');
}
