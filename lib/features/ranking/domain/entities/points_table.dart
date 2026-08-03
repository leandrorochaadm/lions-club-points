import 'package:freezed_annotation/freezed_annotation.dart';

part 'points_table.freezed.dart';

/// Uma linha da tabela de pontos.
@freezed
abstract class PointsTableRow with _$PointsTableRow {
  const factory PointsTableRow({
    required String name,
    required int points,

    /// Frase que explica o tipo a quem não o cadastrou.
    ///
    /// Ganhou lugar aqui no mesmo movimento em que a coluna `kind` saiu, e não é
    /// coincidência: `kind` dizia de qual dos dois catálogos a linha vinha, e a
    /// descrição diz o que a linha significa. A primeira era informação sobre a
    /// estrutura do banco; a segunda é a que o associado precisa.
    String? description,
  }) = _PointsTableRow;

  const PointsTableRow._();
}

/// Quanto vale cada tipo de participação.
///
/// Tela pública: o associado descobre como ganhar pontos sem precisar perguntar
/// a ninguém. Os valores são sempre os atuais, sem manutenção manual.
///
/// **Uma lista, não duas.** Antes havia `activityTypes` e `bonusReasons`,
/// exibidas em grupos separados com um cabeçalho cada. Os dois catálogos eram o
/// mesmo catálogo, e o associado que lê a tabela nunca precisou saber em qual
/// metade um item estava — ele precisa saber quanto vale.
@freezed
abstract class PointsTable with _$PointsTable {
  const factory PointsTable({required List<PointsTableRow> rows}) = _PointsTable;

  /// Monta a tabela já na ordem em que é lida: **alfabética**. A ordenação é do
  /// domínio porque é o que o requisito pede da tela, não escolha de layout.
  factory PointsTable.from(List<PointsTableRow> rows) => PointsTable(rows: _sorted(rows));

  const PointsTable._();

  static List<PointsTableRow> _sorted(List<PointsTableRow> rows) =>
      [...rows]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  /// Usado pela tela para decidir entre conteúdo e estado vazio. Com uma lista
  /// só, deixa de ser a conjunção de duas — e o caso em que uma estava vazia e a
  /// outra não deixa de existir.
  bool get isEmpty => rows.isEmpty;
}
