// Chaves de widget — ver `core/ui/keys.dart`.

import 'package:flutter/widgets.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';

/// Chaves da tela de acessos do clube (`AccessesPage`).
abstract final class AccessesKeys {
  /// Botão "Dar acesso" do cargo sem ninguém, por [role].
  static Key grantButton(ClubRole role) => Key('accesses-grant-${role.name}');

  /// Botão de menu (⋮) do cargo já ocupado, por [role].
  static Key moreMenu(ClubRole role) => Key('accesses-more-menu-${role.name}');

  /// Item "Trocar pessoa" do menu, por [role].
  static Key changeOption(ClubRole role) =>
      Key('accesses-change-option-${role.name}');

  /// Item "Devolver o acesso" do menu, por [role].
  static Key resetOption(ClubRole role) =>
      Key('accesses-reset-option-${role.name}');

  /// Campo de WhatsApp no diálogo de concessão de acesso.
  static const Key whatsAppField = Key('accesses-whatsapp-field');

  /// Botão "Confirmar" do diálogo de WhatsApp.
  static const Key whatsAppConfirm = Key('accesses-whatsapp-confirm');

  /// Botão "Voltar" do diálogo de WhatsApp.
  static const Key whatsAppBack = Key('accesses-whatsapp-back');

  /// Opção de associado na lista de escolha, por [memberId].
  static Key memberOption(String memberId) =>
      Key('accesses-member-option-$memberId');
}

/// Chaves da tela de encerramento do ano (`CloseYearPage`).
abstract final class CloseYearKeys {
  /// A `SubmitBar` de encerrar o ano — o botão em si não tem chave própria,
  /// então o teste localiza o `ElevatedButton` descendente desta.
  static const Key submitBar = Key('close-year-submit-bar');
}

/// Chaves da tela de cadastro do clube (`RegisterClubPage`).
abstract final class RegisterClubKeys {
  static const Key nameField = Key('register-club-name-field');
  static const Key cnpjField = Key('register-club-cnpj-field');
  static const Key cityField = Key('register-club-city-field');
  static const Key stateField = Key('register-club-state-field');
  static const Key divisionField = Key('register-club-division-field');
  static const Key districtField = Key('register-club-district-field');
  static const Key addressField = Key('register-club-address-field');
  static const Key presidentNameField = Key(
    'register-club-president-name-field',
  );
  static const Key presidentPhoneField = Key(
    'register-club-president-phone-field',
  );
  static const Key secretaryNameField = Key(
    'register-club-secretary-name-field',
  );
  static const Key secretaryPhoneField = Key(
    'register-club-secretary-phone-field',
  );

  /// A `SubmitBar` de cadastrar o clube — o botão em si não tem chave própria,
  /// então o teste localiza o `ElevatedButton` descendente desta.
  static const Key submitBar = Key('register-club-submit-bar');
}

/// Chaves do menu do clube (`ClubMenu`).
abstract final class ClubMenuKeys {
  static const Key activitiesItem = Key('club-menu-activities-item');
  static const Key membersItem = Key('club-menu-members-item');
  static const Key bonusItem = Key('club-menu-bonus-item');
  static const Key activityTypesItem = Key('club-menu-activity-types-item');
  static const Key bonusReasonsItem = Key('club-menu-bonus-reasons-item');
  static const Key accessesItem = Key('club-menu-accesses-item');
  static const Key closeYearItem = Key('club-menu-close-year-item');
  static const Key signOutItem = Key('club-menu-sign-out-item');
}

/// Chaves do diálogo de acesso recém-criado (`showAccessCreatedDialog`).
abstract final class AccessCreatedDialogKeys {
  /// Botão "Depois" — fecha sem copiar a mensagem.
  static const Key laterButton = Key('access-created-later-button');

  /// Botão "Copiar para o WhatsApp" — copia a mensagem para a área de
  /// transferência.
  static const Key copyButton = Key('access-created-copy-button');
}
