// Chaves de widget da área do administrador da plataforma.
//
// Convenção do valor: `<contexto>-<elemento>`, minúsculo, com hífen. Ver a doc
// de `core/ui/keys.dart` para o porquê deste arquivo existir.
library;

import 'package:flutter/widgets.dart';

/// Chaves de `AdminPage` e `AdminClubPage`.
abstract final class AdminKeys {
  // ── Lista de clubes ────────────────────────────────────────────────────
  /// Linha de um clube. Tocá-la abre o detalhe.
  static Key clubRow(String id) => Key('admin-club-row-$id');

  /// Menu de ações na própria linha do clube.
  ///
  /// **Transitório**: sai quando a lista deixar de ter menu e passar a navegar
  /// para a tela de detalhe, onde as ações ganham botões com nome.
  static Key clubMenu(String id) => Key('admin-club-menu-$id');

  // ── Convites de fundação ───────────────────────────────────────────────
  static const Key inviteCard = Key('admin-invite-card');
  static const Key issueInviteButton = Key('admin-issue-invite-button');
  static const Key inviteNoteField = Key('admin-invite-note-field');
  static const Key inviteConfirmButton = Key('admin-invite-confirm-button');

  /// Linha de um convite na lista. O código identifica melhor que a posição:
  /// a ordem muda conforme os convites mudam de estado.
  static Key inviteTile(String code) => Key('admin-invite-tile-$code');
  static Key inviteCopyButton(String code) => Key('admin-invite-copy-$code');
  static Key inviteRevokeButton(String code) => Key('admin-invite-revoke-$code');

  // ── Detalhe do clube ───────────────────────────────────────────────────
  static const Key blockButton = Key('admin-block-button');
  static const Key copyPublicLinkButton = Key('admin-copy-public-link');
  static const Key reopenYearButton = Key('admin-reopen-year-button');
  static Key reopenYearOption(int startYear) => Key('admin-reopen-year-$startYear');

  static Key accessTile(String role) => Key('admin-access-tile-$role');
  static Key accessMenu(String role) => Key('admin-access-menu-$role');
  static Key restoreAccessOption(String role) => Key('admin-restore-access-$role');
  static Key revokeAccessOption(String role) => Key('admin-revoke-access-$role');
  static Key issuePartnerButton(String role) => Key('admin-issue-partner-$role');
  static Key issueAccessLinkButton(String role) => Key('admin-issue-access-link-$role');

  /// Copiar o convite de parceiro **que já existe**, sem emitir outro.
  ///
  /// Por cargo, e não por código: é o cargo que identifica a seção na tela, e
  /// só há um convite pendente por cargo.
  static Key copyPartnerButton(String role) => Key('admin-copy-partner-$role');

  /// Opção de associado nos seletores de "devolver acesso".
  static Key memberOption(String id) => Key('admin-member-option-$id');
}
