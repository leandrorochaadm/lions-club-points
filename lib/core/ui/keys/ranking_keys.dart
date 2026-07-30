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

  /// Botão de ano oferecido quando o ano aberto não tem atividade.
  static Key yearChip(String yearLabel) => Key('ranking-year-chip-$yearLabel');

  /// Copia o texto do ranking para a área de transferência (WhatsApp).
  static const Key copyButton = Key('ranking-copy-button');

  /// Baixa a planilha do ano.
  static const Key downloadButton = Key('ranking-download-button');

  /// Cria a reunião do dia e leva à presença.
  static const Key newMeetingButton = Key('ranking-new-meeting-button');

  /// Lista do extrato do associado.
  static const Key statementList = Key('statement-list');

  /// Faixa de total, no fim do extrato.
  static const Key statementTotal = Key('statement-total');

  /// Lista da tabela de pontos.
  static const Key pointsTableList = Key('points-table-list');
}
