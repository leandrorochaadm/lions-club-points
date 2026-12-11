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
  static Key changeOption(ClubRole role) => Key('accesses-change-option-${role.name}');

  /// Item "Devolver o acesso" do menu, por [role].
  static Key resetOption(ClubRole role) => Key('accesses-reset-option-${role.name}');

  /// Campo de WhatsApp no diálogo de concessão de acesso.
  static const Key whatsAppField = Key('accesses-whatsapp-field');

  /// Botão "Confirmar" do diálogo de WhatsApp.
  static const Key whatsAppConfirm = Key('accesses-whatsapp-confirm');

  /// Botão "Voltar" do diálogo de WhatsApp.
  static const Key whatsAppBack = Key('accesses-whatsapp-back');

  /// Opção de associado na lista de escolha, por [memberId].
  static Key memberOption(String memberId) => Key('accesses-member-option-$memberId');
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

  /// A `SubmitBar` de cadastrar o clube — o botão em si não tem chave própria,
  /// então o teste localiza o `ElevatedButton` descendente desta.
  static const Key submitBar = Key('register-club-submit-bar');

  /// O portão: quem chega sem convite de fundador vê isto no lugar do
  /// formulário. O teste afirma pela chave que **nenhum** campo foi montado.
  static const Key noInvite = Key('register-club-no-invite');
}

/// Keys of the bottom bar of the board (`BoardShell`).
// REQ-105
abstract final class BoardShellKeys {
  static const Key bar = Key('board-shell-bar');
  static const Key pendingApprovals = Key('board-shell-pending-approvals');
  static const Key activities = Key('board-shell-activities');
  static const Key members = Key('board-shell-members');
  static const Key ranking = Key('board-shell-ranking');
  static const Key profile = Key('board-shell-profile');

  /// Badge with the total of pending approvals, on the Aprovações tab.
  static const Key pendingBadge = Key('board-shell-pending-badge');
}

/// Keys of the profile tab of the board (`BoardProfilePage`).
// REQ-106
abstract final class BoardProfileKeys {
  static const Key page = Key('board-profile-page');
  static const Key activityTypes = Key('board-profile-activity-types');
  static const Key accesses = Key('board-profile-accesses');
  static const Key closeYear = Key('board-profile-close-year');
  static const Key signOut = Key('board-profile-sign-out');
}

/// Chaves do diálogo de acesso recém-criado (`showAccessCreatedDialog`).
abstract final class AccessCreatedDialogKeys {
  /// Botão "Depois" — fecha sem copiar a mensagem.
  static const Key laterButton = Key('access-created-later-button');

  /// Botão "Copiar para o WhatsApp" — copia a mensagem para a área de
  /// transferência.
  static const Key copyButton = Key('access-created-copy-button');
}

/// Chaves da tela de aceite do convite (`InvitePage`).
abstract final class InviteKeys {
  static const Key codeField = Key('invite-code-field');
  static const Key nameField = Key('invite-name-field');
  static const Key phoneField = Key('invite-phone-field');
  static const Key passwordField = Key('invite-password-field');
  static const Key confirmationField = Key('invite-confirmation-field');

  /// **Um botão só para os dois campos de senha.** Dois independentes
  /// deixariam um visível e o outro escondido — que é justamente quando o erro
  /// de digitação passa.
  static const Key togglePassword = Key('invite-toggle-password');

  static const Key presidentOption = Key('invite-president-option');
  static const Key secretaryOption = Key('invite-secretary-option');
  static const Key submitBar = Key('invite-submit-bar');

  /// Botão dos estados que não montam formulário: "Continuar" e "Ir para a
  /// entrada".
  static const Key wayOutButton = Key('invite-way-out-button');
}

/// Chaves do diálogo do convite recém-emitido (`showInviteCreatedDialog`).
abstract final class InviteCreatedDialogKeys {
  static const Key laterButton = Key('invite-created-later-button');
  static const Key copyButton = Key('invite-created-copy-button');
}

/// Chaves do cartão do convite pendente, na tela de acessos.
abstract final class PartnerInviteKeys {
  static const Key card = Key('partner-invite-card');
  static const Key copyButton = Key('partner-invite-copy-button');
  static const Key revokeButton = Key('partner-invite-revoke-button');
  static const Key issueButton = Key('partner-invite-issue-button');
}
