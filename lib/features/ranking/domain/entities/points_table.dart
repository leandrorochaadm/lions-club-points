import 'package:freezed_annotation/freezed_annotation.dart';

part 'points_table.freezed.dart';

/// Uma linha da tabela de pontos.
@freezed
abstract class PointsTableRow with _$PointsTableRow {
  const factory PointsTableRow({required String name, required int points}) =
      _PointsTableRow;

  const PointsTableRow._();
}

/// Quanto vale cada tipo de atividade e cada motivo de pontos avulsos.
///
/// Tela pública: o associado descobre como ganhar pontos sem precisar
/// perguntar a ninguém. Os valores são sempre os atuais, sem manutenção
/// manual.
@freezed
abstract class PointsTable with _$PointsTable {
  const factory PointsTable({
    required List<PointsTableRow> activityTypes,
    required List<PointsTableRow> bonusReasons,
  }) = _PointsTable;

  /// Monta a tabela já na ordem em que é lida: **alfabética dentro de cada
  /// grupo**. A ordenação é do domínio porque é o que o requisito pede da
  /// tela, não uma escolha de layout.
  factory PointsTable.from({
    required List<PointsTableRow> activityTypes,
    required List<PointsTableRow> bonusReasons,
  }) => PointsTable(
    activityTypes: _sorted(activityTypes),
    bonusReasons: _sorted(bonusReasons),
  );

  const PointsTable._();

  static List<PointsTableRow> _sorted(List<PointsTableRow> rows) =>
      [...rows]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));

  bool get isEmpty => activityTypes.isEmpty && bonusReasons.isEmpty;
}
