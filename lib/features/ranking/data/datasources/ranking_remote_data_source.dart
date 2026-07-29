import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Acesso ao Supabase para ranking, extrato e tabela de pontos.
///
/// A leitura pública sai por funções `public_*`, que exigem o slug: nenhuma
/// tabela é exposta ao visitante anônimo, e é isso que mantém o slug
/// não-enumerável.
class RankingRemoteDataSource with RemoteDataSource {
  const RankingRemoteDataSource(this._client);

  final SupabaseClient _client;

  Future<List<MemberScoreModel>> scores(String clubId, int year) =>
      run(() async {
        final rows = await _client.rpc<List<dynamic>>(
          'club_ranking',
          params: {'p_club_id': clubId, 'p_year': year},
        );
        return _mapScores(rows);
      });

  Future<List<MemberScoreModel>> publicScores(String slug, int year) =>
      run(() async {
        final rows = await _client.rpc<List<dynamic>>(
          'public_ranking',
          params: {'p_slug': slug, 'p_year': year},
        );
        return _mapScores(rows);
      });

  Future<List<StatementEntryModel>> statement(String memberId, int year) =>
      run(() async {
        final rows = await _client.rpc<List<dynamic>>(
          'member_statement',
          params: {'p_member_id': memberId, 'p_year': year},
        );
        return _mapStatement(rows);
      });

  /// Extrato público. A função devolve vazio para quem não aparece no ranking
  /// daquele ano — dirigente ou quem saiu do clube —, e é o repositório que
  /// traduz isso em "não encontrado".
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

  Future<List<PointsTableRowModel>> publicPointsTable(String slug) =>
      run(() async {
        final rows = await _client.rpc<List<dynamic>>(
          'public_points_table',
          params: {'p_slug': slug},
        );
        return rows
            .cast<Map<String, dynamic>>()
            .map(PointsTableRowModel.fromJson)
            .toList();
      });

  /// Tabela de pontos do clube logado, lida direto das tabelas.
  Future<List<PointsTableRowModel>> pointsTable(String clubId) => run(() async {
    final types = await _client
        .from('activity_type')
        .select('name, default_points')
        .eq('club_id', clubId)
        .isFilter('archived_at', null);
    final reasons = await _client
        .from('bonus_reason')
        .select('name, default_points')
        .eq('club_id', clubId)
        .isFilter('archived_at', null);

    return [
      for (final row in types)
        PointsTableRowModel(
          kind: 'activity_type',
          name: row['name'] as String,
          points: (row['default_points'] as num).toInt(),
        ),
      for (final row in reasons)
        PointsTableRowModel(
          kind: 'bonus_reason',
          name: row['name'] as String,
          points: (row['default_points'] as num).toInt(),
        ),
    ];
  });

  /// Nome do associado, para o cabeçalho do extrato de quem não está no
  /// ranking (dirigente do ano, quem saiu) — caminho só com sessão.
  Future<String> memberName(String memberId) => run(() async {
    final row = await _client
        .from('member')
        .select('first_name, last_name')
        .eq('id', memberId)
        .single();
    return '${row['first_name']} ${row['last_name']}';
  });

  List<MemberScoreModel> _mapScores(List<dynamic> rows) =>
      rows.cast<Map<String, dynamic>>().map(MemberScoreModel.fromJson).toList();

  List<StatementEntryModel> _mapStatement(List<dynamic> rows) => rows
      .cast<Map<String, dynamic>>()
      .map(StatementEntryModel.fromJson)
      .toList();
}
