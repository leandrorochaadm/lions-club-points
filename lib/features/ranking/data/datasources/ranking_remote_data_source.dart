import 'package:lions_club_points/features/club/data/models/club_access_model.dart';
import 'package:lions_club_points/features/club/data/models/term_model.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';
import 'package:lions_club_points/features/ranking/data/datasources/supabase_ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/models/public_snapshot_models.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

/// Contrato do datasource de ranking, extrato e tabela de pontos.
///
/// Implementado pelo PocketBase, pelo legado e pelo mock do teste.
abstract interface class RankingRemoteDataSource {
  /// Legado da migração: nada em produção usa; fica enquanto testes antigos dependem disto.
  factory RankingRemoteDataSource(SupabaseClient client) = SupabaseRankingRemoteDataSource;

  /// Legado: pontuações apuradas no servidor.
  Future<List<MemberScoreModel>> scores(String clubId, int year);

  Future<List<MemberScoreModel>> publicScores(String slug, int year);

  /// Legado: extrato apurado no servidor.
  Future<List<StatementEntryModel>> statement(String memberId, int year);

  Future<List<StatementEntryModel>> publicStatement({
    required String slug,
    required int year,
    required String memberId,
  });

  Future<MemberScoreModel?> publicStatementHeader({
    required String slug,
    required int year,
    required String memberId,
  });

  Future<List<PointsTableRowModel>> publicPointsTable(String slug);

  /// Tabela de pontos do clube de quem pede.
  Future<List<PointsTableRowModel>> pointsTable(String clubId);

  /// Legado: nome para o cabeçalho do extrato.
  Future<String> memberName(String memberId);

  /// Leitura crua: todos os associados do clube, inclusive inativos.
  Future<List<MemberModel>> members(String clubId);

  /// Leitura crua de um associado.
  Future<MemberModel> member(String memberId);

  /// Leitura crua: acessos vivos do clube, com o nome do associado.
  Future<List<ClubAccessModel>> accesses(String clubId);

  /// Leitura crua: mandatos do ano pedido.
  Future<List<TermModel>> terms(String clubId, int year);

  /// Leitura pública pelo slug: cópia pronta do clube (`public_club`), ou
  /// `null` se não existe, está bloqueado ou não foi publicada.
  Future<PublicClubSnapshotModel?> publicClub(String slug);

  /// Leitura pública pelo slug: cópia pronta de um ano (`public_year`).
  Future<PublicYearSnapshotModel?> publicYear(String slug, int year);

  /// Leitura do dirigente pelo clube: o ano já foi publicado?
  Future<bool> hasPublicYear(String clubId, int year);

  /// Escrita do dirigente pelo clube: grava `public_club` e depois `public_year`.
  Future<void> savePublicSnapshot(PublicClubSnapshotModel club, PublicYearSnapshotModel year);
}
