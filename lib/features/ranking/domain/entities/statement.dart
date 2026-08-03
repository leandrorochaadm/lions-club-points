import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';

part 'statement.freezed.dart';

/// Uma linha do extrato: a presença do associado numa participação.
///
/// **Não há mais `kind`.** O enum `ParticipationKind` distinguia presença de
/// lançamento avulso, e essa distinção era o que a unificação apagou — as duas
/// eram a mesma coisa guardada em tabelas diferentes. A tela de extrato nunca o
/// usou: ela sempre mostrou data, rótulo, observação e pontos.
@freezed
abstract class StatementEntry with _$StatementEntry {
  const factory StatementEntry({
    required DateTime date,

    /// Nome da participação.
    required String label,
    required int points,

    /// Observação da participação: o que aconteceu, onde, com que impacto.
    ///
    /// Opcional, e vale para **todos** os participantes — é a participação que é
    /// descrita, não a pessoa. Era obrigatória no lançamento avulso e inexistente
    /// na presença; hoje é um campo só, com uma regra só.
    String? note,

    /// Causa global do Lions a que a participação se aplica, quando se aplica.
    ///
    /// Nula na maioria das linhas: reunião ordinária não serve causa nenhuma.
    String? cause,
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

  /// Participações: cada linha do extrato conta uma.
  int get participations => entries.length;

  /// Entradas em ordem de data, como o extrato é lido.
  List<StatementEntry> get byDate => [...entries]..sort((a, b) => a.date.compareTo(b.date));

  bool get isEmpty => entries.isEmpty;
}
