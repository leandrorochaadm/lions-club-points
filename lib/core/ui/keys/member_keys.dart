import 'package:flutter/widgets.dart';

/// Chaves da tela de lista de associados (`MembersPage`).
abstract final class MembersPageKeys {
  /// Botão de adicionar associado avulso, na barra superior.
  static const Key addButton = Key('members-add-button');

  /// `AsyncView` do clube atual — usado para localizar o estado de
  /// carregamento/erro/tentar de novo antes do clube chegar.
  static const Key clubAsyncView = Key('members-club-async-view');

  /// `AsyncView` da lista de associados — usado para localizar o estado de
  /// carregamento/erro/tentar de novo antes da lista chegar.
  static const Key listAsyncView = Key('members-list-async-view');

  /// Ação de "colar lista de nomes" no estado vazio.
  static const Key emptyPasteAction = Key('members-empty-paste-action');

  /// Botão fixo, na parte de baixo, de "colar lista de nomes".
  static const Key pasteButton = Key('members-paste-button');

  /// A lista de associados em si.
  static const Key list = Key('members-list');

  /// Linha de um associado específico.
  static Key tile(String memberId) => Key('members-tile-$memberId');

  /// Menu de ações (ver extrato, renomear, alternar disputa) de um associado.
  static Key menu(String memberId) => Key('members-menu-$memberId');

  /// Item "ver extrato" do menu de um associado.
  static Key menuStatement(String memberId) =>
      Key('members-menu-statement-$memberId');

  /// Item "editar nome" do menu de um associado.
  static Key menuRename(String memberId) =>
      Key('members-menu-rename-$memberId');

  /// Item "marcar/trazer de volta à disputa" do menu de um associado.
  static Key menuToggle(String memberId) =>
      Key('members-menu-toggle-$memberId');
}

/// Chaves do diálogo de nome (cadastro avulso e correção de nome).
abstract final class MemberNameDialogKeys {
  /// Campo de texto do nome completo.
  static const Key nameField = Key('member-name-dialog-name-field');

  /// Botão de voltar/cancelar, sem salvar.
  static const Key backButton = Key('member-name-dialog-back-button');

  /// Botão de salvar.
  static const Key saveButton = Key('member-name-dialog-save-button');
}

/// Chaves da tela de colar lista de nomes (`PasteMembersPage`).
abstract final class PasteMembersKeys {
  /// `AsyncView` do clube atual — usado para localizar o estado de
  /// carregamento/erro/tentar de novo antes do clube chegar.
  static const Key clubAsyncView = Key('paste-members-club-async-view');

  /// Campo de texto onde a lista é colada.
  static const Key namesField = Key('paste-members-names-field');

  /// Texto com a contagem de nomes reconhecidos.
  static const Key recognizedCount = Key('paste-members-recognized-count');

  /// Texto com as linhas recusadas por falta de sobrenome.
  static const Key rejectedNames = Key('paste-members-rejected-names');

  /// `SubmitBar` do envio da lista colada — o botão em si é interno ao
  /// `core/ui/submit_bar.dart`; esta chave localiza a barra para achar o botão
  /// por `find.descendant`.
  static const Key submitBar = Key('paste-members-submit-bar');
}
