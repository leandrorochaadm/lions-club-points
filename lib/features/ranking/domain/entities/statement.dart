import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';

part 'statement.freezed.dart';

/// De onde veio uma participação.
enum ParticipationKind {
  /// Presença numa atividade.
  attendance,

  /// Lançamento avulso de pontos.
  bonus;

  static ParticipationKind fromValue(String value) =>
      value == 'bonus' ? ParticipationKind.bonus : ParticipationKind.attendance;
}

/// Uma linha do extrato: uma presença ou um lançamento avulso.
@freezed
abstract class StatementEntry with _$StatementEntry {
  const factory StatementEntry({
    required DateTime date,
    required ParticipationKind kind,

    /// Nome da atividade, ou motivo do lançamento avulso.
    required String label,
    required int points,

    /// Observação — existe só no lançamento avulso, onde é obrigatória.
    String? note,
  }) = _StatementEntry;

  const StatementEntry._();
}

/// Extrato de um associado num ano leonístico: como o total dele se formou.
@freezed
abstract class Statement with _$Statement {
  const factory Statement({
    required String memberId,
    required String memberName,
    required LionsYear year,
    required List<StatementEntry> entries,

    /// Posição no ranking do ano. `null` para quem não concorre — dirigente do
    /// ano ou quem saiu do clube —, cujo extrato só é alcançável com login.
    int? position,
  }) = _Statement;

  const Statement._();

  /// Soma dos pontos do ano. Calculada no domínio para o extrato bater com o
  /// ranking sem depender de um campo à parte.
  int get total => entries.fold(0, (sum, entry) => sum + entry.points);

  /// Participações: cada presença ou lançamento avulso conta uma.
  int get participations => entries.length;

  /// Entradas em ordem de data, como o extrato é lido.
  List<StatementEntry> get byDate =>
      [...entries]..sort((a, b) => a.date.compareTo(b.date));

  bool get isEmpty => entries.isEmpty;
}
