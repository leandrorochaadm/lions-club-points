// Chaves de widget — ver `core/ui/keys.dart`.

import 'package:flutter/widgets.dart';

/// Chaves da tela de conferência de lançamentos avulsos (`BonusEntriesPage`).
abstract final class BonusEntriesKeys {
  /// `AsyncView` do clube atual.
  static const Key clubAsyncView = Key('bonus-entries-club-async-view');

  /// `AsyncView` da lista de lançamentos do ano.
  static const Key listAsyncView = Key('bonus-entries-list-async-view');

  /// Botão de novo lançamento, na barra superior.
  static const Key addButton = Key('bonus-entries-add-button');

  /// Ação de "novo lançamento" no estado vazio.
  static const Key emptyAddAction = Key('bonus-entries-empty-add-action');

  /// A lista de lançamentos em si.
  static const Key list = Key('bonus-entries-list');

  /// Uma linha de lançamento específica.
  static Key row(String entryId) => Key('bonus-entries-row-$entryId');
}

/// Chaves do novo lançamento avulso (`BonusEntryFormPage`).
abstract final class BonusEntryFormKeys {
  /// `AsyncView` do clube atual.
  static const Key clubAsyncView = Key('bonus-entry-form-club-async-view');

  /// `AsyncView` dos motivos oferecidos.
  static const Key reasonsAsyncView = Key(
    'bonus-entry-form-reasons-async-view',
  );

  /// `AsyncView` dos associados ativos.
  static const Key membersAsyncView = Key(
    'bonus-entry-form-members-async-view',
  );

  /// Seletor do motivo do lançamento.
  static const Key reasonField = Key('bonus-entry-form-reason-field');

  /// Campo/gatilho de escolha da data.
  static const Key dateField = Key('bonus-entry-form-date-field');

  /// Campo da observação.
  static const Key noteField = Key('bonus-entry-form-note-field');

  /// Marcação de um associado como beneficiário do lançamento.
  static Key memberCheckbox(String memberId) =>
      Key('bonus-entry-form-member-checkbox-$memberId');

  /// Botão que marca todos os associados de uma vez.
  static const Key selectAllButton = Key('bonus-entry-form-select-all-button');

  /// Botão que desmarca todos os associados de uma vez.
  static const Key clearSelectionButton = Key(
    'bonus-entry-form-clear-selection-button',
  );

  /// Botão de lançar.
  static const Key submitButton = Key('bonus-entry-form-submit-button');
}

/// Chaves da tela de manutenção de motivos de pontos avulsos
/// (`BonusReasonsPage`).
abstract final class BonusReasonsKeys {
  /// A própria `CatalogPage`, para escopar buscas do restante da tela.
  static const Key page = Key('bonus-reasons-page');
}
