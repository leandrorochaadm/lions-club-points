// Chaves de widget — ver `core/ui/keys.dart`.

import 'package:flutter/widgets.dart';

/// Chaves da feature ranking: tela de ranking (pública e logada), extrato do
/// associado e tabela de pontos.
abstract final class RankingKeys {
  /// Lista do ranking, do 1º ao último.
  static const Key list = Key('ranking-list');

  /// Uma linha do ranking, por associado.
  static Key row(String memberId) => Key('ranking-row-$memberId');

  /// Botão que abre a tabela de pontos.
  static const Key pointsTableButton = Key('ranking-points-table-button');

  /// Seletor de ano, no cabeçalho.
  static const Key yearSelector = Key('ranking-year-selector');

  /// Botão de ano oferecido quando o ano aberto não tem participação.
  static Key yearChip(String yearLabel) => Key('ranking-year-chip-$yearLabel');

  /// Button of the app bar that opens the sign in screen, only to a visitor of the public ranking.
  static const Key signInButton = Key('ranking-sign-in-button');

  /// Menu "⋮" of the app bar, only on the board ranking.
  static const Key actionsMenu = Key('ranking-actions-menu');

  /// Item that copies the ranking text to the clipboard (WhatsApp).
  static const Key copyItem = Key('ranking-copy-item');

  /// Item that downloads the sheet of the year.
  static const Key downloadItem = Key('ranking-download-item');

  /// Item that opens the points table.
  static const Key pointsTableItem = Key('ranking-points-table-item');

  /// Opens the activity form (REQ-060).
  static const Key newMeetingButton = Key('ranking-new-meeting-button');

  /// Faixa que avisa o dirigente de que ele não pontua no ano — e, tocada,
  /// abre a explicação inteira.
  static const Key officerBanner = Key('ranking-officer-banner');

  /// Diálogo com a explicação inteira, aberto pela faixa ou, sozinho, no
  /// primeiro acesso do dirigente.
  static const Key officerDialog = Key('ranking-officer-dialog');

  /// Único jeito de sair do diálogo quando ele exige o "Entendi".
  static const Key officerDialogClose = Key('ranking-officer-dialog-close');

  /// Lista do extrato do associado.
  static const Key statementList = Key('statement-list');

  /// Faixa de total, no fim do extrato.
  static const Key statementTotal = Key('statement-total');

  /// Lista da tabela de pontos.
  static const Key pointsTableList = Key('points-table-list');
}
