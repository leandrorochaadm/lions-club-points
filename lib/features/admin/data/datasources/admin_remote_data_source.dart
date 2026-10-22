import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/admin/data/models/admin_models.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Acesso ao Supabase para a área do administrador da plataforma.
///
/// Devolve **models**, nunca entidades: converter é papel do repositório. E não
/// decide nada — as recusas ("cargo ocupado", "ninguém ocupa esse cargo") vêm
/// das funções da `0017`, que são o guardião de verdade.
class AdminRemoteDataSource with RemoteDataSource {
  const AdminRemoteDataSource(this._client);

  final SupabaseClient _client;

  String? get _userId => _client.auth.currentUser?.id;

  /// Clubes da plataforma.
  ///
  /// Consulta direta, e não função: a política de leitura de `club` já deixa o
  /// administrador ver todos, e não há decisão a tomar aqui.
  Future<List<AdminClubModel>> listClubs() => run(() async {
    final rows = await _client.from('club').select('id, name, state, blocked_at, member(count)').order('name');

    return rows.map((row) => AdminClubModel.fromJson(_withMemberCount(row))).toList();
  });

  /// Achata o `member(count)` do PostgREST num campo simples.
  ///
  /// A contagem não chega como número: vem como `[{"count": 3}]`, uma lista com
  /// um objeto. É forma de transporte, não regra — por isso o desembrulho mora
  /// aqui, e não no model nem no repositório.
  Map<String, dynamic> _withMemberCount(Map<String, dynamic> row) {
    final counts = row['member'] as List<dynamic>?;
    return {
      ...row,
      'member_count': counts == null || counts.isEmpty
          ? 0
          : ((counts.first as Map<String, dynamic>)['count'] as num).toInt(),
    };
  }

  Future<AdminClubDetailModel> clubDetail(String clubId) => run(() async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'admin_club_detail',
      params: {'p_club_id': clubId},
    );
    return AdminClubDetailModel.fromJson(row);
  });

  /// Bloqueia ou desbloqueia o clube.
  ///
  /// Escrita direta: a política `club_write` da `0005` já restringe ao
  /// administrador, e não há nada a decidir além de gravar a data.
  Future<void> setBlocked({required String clubId, required bool blocked}) => run(() async {
    await _client
        .from('club')
        .update({'blocked_at': blocked ? DateTime.now().toIso8601String() : null})
        .eq('id', clubId);
  });

  Future<void> reopenYear({required String clubId, required LionsYear year}) => run(() async {
    await _client
        .from('lions_year_status')
        .update({
          'closed_at': null,
          'reopened_at': DateTime.now().toIso8601String(),
          'reopened_by': _userId,
        })
        .eq('club_id', clubId)
        .eq('lions_year', year.startYear);
  });

  /// Aponta o cargo para outro associado, criando o vínculo se não houver.
  ///
  /// `onConflict` cobre os dois casos com uma escrita só: o cargo vago (insere)
  /// e o ocupado por outra pessoa (atualiza).
  Future<void> restoreAccess({
    required String clubId,
    required ClubRole role,
    required String memberId,
    required String authUserId,
  }) => run(() async {
    await _client.from('club_access').upsert({
      'club_id': clubId,
      'role': role.apiValue,
      'member_id': memberId,
      'auth_user_id': authUserId,
      'created_by': _userId,
    }, onConflict: 'club_id, role');
  });

  Future<void> revokeAccess({required String clubId, required ClubRole role}) => run(
    () => _client.rpc<void>(
      'admin_revoke_access',
      params: {'p_club_id': clubId, 'p_role': role.apiValue},
    ),
  );

  Future<PartnerInviteModel> issuePartnerInvite({
    required String clubId,
    required ClubRole role,
  }) => run(() async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'admin_issue_partner_invite',
      params: {'p_club_id': clubId, 'p_role': role.apiValue},
    );
    return PartnerInviteModel.fromJson(row);
  });

  Future<List<AdminInviteModel>> listFounderInvites() => run(() async {
    final rows = await _client.rpc<List<dynamic>>('list_founder_invites');
    return rows.map((row) => AdminInviteModel.fromJson(row as Map<String, dynamic>)).toList();
  });

  Future<AdminInviteModel> issueFounderInvite(String note) => run(() async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'issue_founder_invite',
      params: {'p_note': note},
    );
    return AdminInviteModel.fromJson(row);
  });

  Future<void> revokeFounderInvite(String code) => run(
    () => _client.rpc<void>('revoke_founder_invite', params: {'p_code': code}),
  );
}
