import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';

/// Contrato de leitura do ranking, do extrato e da tabela de pontos.
///
/// Devolve **pontuações apuradas**, não posições: transformar pontuação em
/// posição é decisão do domínio, em `Ranking.from`.
abstract interface class RankingRepository {
  /// Quem concorre e quanto somou, no ano. Já vem sem os dirigentes daquele
  /// ano e sem quem saiu do clube — a elegibilidade é decidida na consulta,
  /// que implementa a regra sem tomá-la.
  Future<Result<List<MemberScore>>> scores(String clubId, LionsYear year);

  /// Idem, pelo endereço público. Slug inexistente ou clube bloqueado
  /// respondem [NotFound].
  Future<Result<List<MemberScore>>> publicScores(String slug, LionsYear year);

  /// Extrato de qualquer associado — inclusive dirigentes e quem saiu.
  /// Exige sessão.
  Future<Result<Statement>> statement(String memberId, LionsYear year);

  /// Extrato pelo endereço público, **só de quem aparece no ranking daquele
  /// ano**. Para os demais, responde [NotFound].
  Future<Result<Statement>> publicStatement({
    required String slug,
    required LionsYear year,
    required String memberId,
  });

  Future<Result<PointsTable>> pointsTable(String clubId);

  Future<Result<PointsTable>> publicPointsTable(String slug);
}
