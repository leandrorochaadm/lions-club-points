import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/public_snapshot.dart';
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

  /// **Legado.** A página pública lê o snapshot ([PublicSnapshotRepository]);
  /// este método sai no passo 27.
  ///
  /// Idem, pelo endereço público. Slug inexistente ou clube bloqueado
  /// respondem [NotFound].
  Future<Result<List<MemberScore>>> publicScores(String slug, LionsYear year);

  /// **Legado.** O extrato logado é calculado por `ComputeScores`; este método
  /// sai no passo 27.
  ///
  /// Extrato de qualquer associado — inclusive dirigentes e quem saiu.
  /// Exige sessão.
  Future<Result<Statement>> statement(String memberId, LionsYear year);

  /// **Legado.** A página pública lê o snapshot; este método sai no passo 27.
  ///
  /// Extrato pelo endereço público, **só de quem aparece no ranking daquele
  /// ano**. Para os demais, responde [NotFound].
  Future<Result<Statement>> publicStatement({
    required String slug,
    required LionsYear year,
    required String memberId,
  });

  Future<Result<PointsTable>> pointsTable(String clubId);

  /// **Legado.** A página pública lê o snapshot; este método sai no passo 27.
  Future<Result<PointsTable>> publicPointsTable(String slug);
}

/// Cópia pronta da página pública: leitura pelo endereço e publicação pelo
/// dirigente.
///
/// Fica à parte do [RankingRepository] para não mudar o contrato que os fakes
/// dos testes implementam; o passo 27 junta os dois.
abstract interface class PublicSnapshotRepository {
  /// Cópia do clube pelo endereço público. Slug inexistente, clube bloqueado
  /// ou snapshot ainda não publicado → `Success(null)`, não [NotFound]. Quem
  /// decide o que mostrar é o caso de uso.
  Future<Result<PublicClubSnapshot?>> publicClub(String slug);

  /// Cópia de um ano pelo endereço público. Mesmas respostas de [publicClub].
  Future<Result<PublicYearSnapshot?>> publicYear(String slug, LionsYear year);

  /// O ano já foi publicado? Pelo id do clube, só para quem é dirigente dele
  /// (ou superuser).
  Future<Result<bool>> hasPublicYear(String clubId, LionsYear year);

  /// Grava `public_club` e depois `public_year`, cada um com "atualiza ou cria".
  Future<Result<void>> savePublicSnapshot(PublicClubSnapshot club, PublicYearSnapshot year);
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
