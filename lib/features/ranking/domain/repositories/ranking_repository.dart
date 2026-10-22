import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';

/// Contrato de leitura do ranking, do extrato e da tabela de pontos.
///
/// Devolve **pontuações apuradas**, não posições: transformar pontuação em
/// posição é decisão do domínio, em `Ranking.from`. A elegibilidade é decidida
/// no domain (`ScoreCalculator`).
abstract interface class RankingRepository {
  /// **Legado.** O ranking logado é calculado por `ComputeScores`; este método
  /// sai no passo 27.
  ///
  /// Quem concorre e quanto somou, no ano. Já vem sem os dirigentes daquele
  /// ano e sem quem saiu do clube.
  Future<Result<List<MemberScore>>> scores(String clubId, LionsYear year);

  /// Idem, pelo endereço público. Slug inexistente ou clube bloqueado
  /// respondem [NotFound].
  Future<Result<List<MemberScore>>> publicScores(String slug, LionsYear year);

  /// **Legado.** O extrato logado é calculado por `ComputeScores`; este método
  /// sai no passo 27.
  ///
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

/// Leituras cruas que alimentam o `ScoreCalculator`, sem filtro de regra.
///
/// `members` traz **todos** os associados, inclusive inativos. `accesses` traz
/// todos os acessos vivos do clube. `terms` traz só os mandatos do ano pedido.
abstract interface class RankingSourceRepository {
  Future<Result<List<Member>>> members(String clubId);

  Future<Result<Member>> member(String memberId);

  Future<Result<List<ClubAccess>>> accesses(String clubId);

  Future<Result<List<Term>>> terms(String clubId, LionsYear year);
}
