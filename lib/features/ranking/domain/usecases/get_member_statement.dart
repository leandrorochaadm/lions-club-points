import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/domain/usecases/compute_scores.dart';

/// Extrato logado de um associado.
///
/// Com [ComputeScores], calcula no domain. Sem ele, vale o caminho legado
/// (`RankingRepository.statement`), que existe só até o passo 27.
class GetMemberStatement {
  const GetMemberStatement(this._ranking, {ComputeScores? compute}) : _compute = compute;

  final RankingRepository _ranking;
  final ComputeScores? _compute;

  Future<Result<Statement>> call(String memberId, LionsYear year) =>
      _compute?.statement(memberId, year) ?? _ranking.statement(memberId, year);
}
