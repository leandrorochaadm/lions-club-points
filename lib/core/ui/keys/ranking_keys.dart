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

  /// Ícone que abre o menu do clube, só no acesso logado.
  static const Key menuButton = Key('ranking-menu-button');

  /// Seletor de ano, no cabeçalho.
  static const Key yearSelector = Key('ranking-year-selector');

  /// Botão de ano oferecido quando o ano aberto não tem participação.
  static Key yearChip(String yearLabel) => Key('ranking-year-chip-$yearLabel');

  /// Copia o texto do ranking para a área de transferência (WhatsApp).
  static const Key copyButton = Key('ranking-copy-button');

  /// Baixa a planilha do ano.
  static const Key downloadButton = Key('ranking-download-button');

  /// Cadastra a reunião de hoje, sem sair da tela.
  static const Key newMeetingButton = Key('ranking-new-meeting-button');

  /// Bottom sheet where the activity type of the quick meeting is chosen.
  static const Key meetingTypeSheet = Key('ranking-meeting-type-sheet');

  /// One activity type offered in [meetingTypeSheet].
  static Key meetingTypeOption(String typeId) => Key('ranking-meeting-type-$typeId');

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
