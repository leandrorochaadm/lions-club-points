import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/club/data/models/club_access_model.dart';
import 'package:lions_club_points/features/club/data/models/term_model.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';
import 'package:lions_club_points/features/ranking/data/datasources/ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/models/public_snapshot_models.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

/// Legado da migração: as leituras públicas deixaram de passar por aqui em
/// produção (a página pública lê o snapshot); seguem só para o caminho legado e
/// o teste antigo. Apagado no passo 27.
///
/// A leitura pública sai por funções `public_*`, que exigem o slug.
class SupabaseRankingRemoteDataSource with RemoteDataSource implements RankingRemoteDataSource {
  const SupabaseRankingRemoteDataSource(this._client);

  final SupabaseClient _client;

  @override
  Future<List<MemberScoreModel>> scores(String clubId, int year) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'club_ranking',
      params: {'p_club_id': clubId, 'p_year': year},
    );
    return _mapScores(rows);
  });

  @override
  Future<List<MemberScoreModel>> publicScores(String slug, int year) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'public_ranking',
      params: {'p_slug': slug, 'p_year': year},
    );
    return _mapScores(rows);
  });

  @override
  Future<List<StatementEntryModel>> statement(String memberId, int year) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'member_statement',
      params: {'p_member_id': memberId, 'p_year': year},
    );
    return _mapStatement(rows);
  });

  /// Extrato público. A função devolve vazio para quem não aparece no ranking
  /// daquele ano — dirigente ou quem saiu do clube —, e é o repositório que
  /// traduz isso em "não encontrado".
  @override
  Future<List<StatementEntryModel>> publicStatement({
    required String slug,
    required int year,
    required String memberId,
  }) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'public_statement',
      params: {'p_slug': slug, 'p_year': year, 'p_member_id': memberId},
    );
    return _mapStatement(rows);
  });

  /// Cabeçalho do extrato público: nome, total e posição.
  @override
  Future<MemberScoreModel?> publicStatementHeader({
    required String slug,
    required int year,
    required String memberId,
  }) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'public_statement_header',
      params: {'p_slug': slug, 'p_year': year, 'p_member_id': memberId},
    );
    final mapped = _mapScores(rows);
    return mapped.isEmpty ? null : mapped.first;
  });

  @override
  Future<List<PointsTableRowModel>> publicPointsTable(String slug) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'public_points_table',
      params: {'p_slug': slug},
    );
    return rows.cast<Map<String, dynamic>>().map(PointsTableRowModel.fromJson).toList();
  });

  /// Tabela de pontos do clube logado, lida direto da tabela.
  ///
  /// **Uma consulta, e não duas.** Havia uma segunda leitura em `bonus_reason`
  /// para compor o outro grupo da tabela; com o catálogo único ela deixou de
  /// existir, e com ela o caminho em que uma das duas falhava e a tabela saía
  /// pela metade sem ninguém notar.
  @override
  Future<List<PointsTableRowModel>> pointsTable(String clubId) => run(() async {
    final types = await _client
        .from('activity_type')
        .select('name, description, default_points')
        .eq('club_id', clubId)
        .isFilter('archived_at', null);

    return [
      for (final row in types)
        PointsTableRowModel(
          name: row['name'] as String,
          description: row['description'] as String?,
          points: (row['default_points'] as num).toInt(),
        ),
    ];
  });

  /// Nome do associado, para o cabeçalho do extrato de quem não está no
  /// ranking (dirigente do ano, quem saiu) — caminho só com sessão.
  @override
  Future<String> memberName(String memberId) => run(() async {
    final row = await _client.from('member').select('first_name, last_name').eq('id', memberId).single();
    return '${row['first_name']} ${row['last_name']}';
  });

  @override
  Future<List<MemberModel>> members(String clubId) => throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<MemberModel> member(String memberId) => throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<List<ClubAccessModel>> accesses(String clubId) =>
      throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<List<TermModel>> terms(String clubId, int year) =>
      throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<PublicClubSnapshotModel?> publicClub(String slug) =>
      throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<PublicYearSnapshotModel?> publicYear(String slug, int year) =>
      throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<bool> hasPublicYear(String clubId, int year) => throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<void> savePublicSnapshot(PublicClubSnapshotModel club, PublicYearSnapshotModel year) =>
      throw UnsupportedError('PocketBase only; removed in step 27');

  List<MemberScoreModel> _mapScores(List<dynamic> rows) =>
      rows.cast<Map<String, dynamic>>().map(MemberScoreModel.fromJson).toList();

  List<StatementEntryModel> _mapStatement(List<dynamic> rows) =>
      rows.cast<Map<String, dynamic>>().map(StatementEntryModel.fromJson).toList();
}
