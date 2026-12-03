// Chaves de widget da tela de pedido de cadastro.
//
// Convenção do valor: `<contexto>-<elemento>`, minúsculo, com hífen. Ver a doc
// de `core/ui/keys.dart` para o porquê deste arquivo existir.
library;

import 'package:flutter/widgets.dart';

/// Chaves de `MembershipRequestPage`.
abstract final class MembershipRequestKeys {
  static const Key form = Key('membership-request-form');
  static const Key zipCode = Key('membership-request-zip-code');
  static const Key state = Key('membership-request-state');
  static const Key city = Key('membership-request-city');
  static const Key clubs = Key('membership-request-clubs');
  static const Key noClubInCity = Key('membership-request-no-club-in-city');
  static Key club(String id) => Key('membership-request-club-$id');
  static const Key details = Key('membership-request-details');
  static const Key fullName = Key('membership-request-full-name');
  static const Key whatsApp = Key('membership-request-whatsapp');
  static const Key password = Key('membership-request-password');
  static const Key togglePassword = Key('membership-request-toggle-password');
  static const Key passwordConfirmation = Key('membership-request-password-confirmation');
  static const Key togglePasswordConfirmation = Key('membership-request-toggle-password-confirmation');
  static const Key submitBar = Key('membership-request-submit-bar');
}
