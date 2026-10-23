import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/admin/data/models/admin_models.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Acesso ao SDK antigo para as ações do administrador que ainda não migraram.
///
/// Legado da migração: nada em produção usa; fica enquanto testes antigos dependem disto.
/// Devolve **models**, nunca entidades, e não decide nada.
class LegacyAdminRemoteDataSource with RemoteDataSource {
  LegacyAdminRemoteDataSource(SupabaseClient client) : _client = (() => client);

  /// Resolve o cliente só no primeiro uso, para montar o grafo sem ele.
  const LegacyAdminRemoteDataSource.lazy(this._client);

  final SupabaseClient Function() _client;

  String? get _userId => _client().auth.currentUser?.id;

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
    await _client().from('club_access').upsert({
      'club_id': clubId,
      'role': role.apiValue,
      'member_id': memberId,
      'auth_user_id': authUserId,
      'created_by': _userId,
    }, onConflict: 'club_id, role');
  });

  Future<void> revokeAccess({required String clubId, required ClubRole role}) => run(
    () => _client().rpc<void>(
      'admin_revoke_access',
      params: {'p_club_id': clubId, 'p_role': role.apiValue},
    ),
  );

  Future<PartnerInviteModel> issuePartnerInvite({
    required String clubId,
    required ClubRole role,
  }) => run(() async {
    final row = await _client().rpc<Map<String, dynamic>>(
      'admin_issue_partner_invite',
      params: {'p_club_id': clubId, 'p_role': role.apiValue},
    );
    return PartnerInviteModel.fromJson(row);
  });

  Future<AdminInviteModel> issueFounderInvite(String note) => run(() async {
    final row = await _client().rpc<Map<String, dynamic>>(
      'issue_founder_invite',
      params: {'p_note': note},
    );
    return AdminInviteModel.fromJson(row);
  });

  Future<void> revokeFounderInvite(String code) => run(
    () => _client().rpc<void>('revoke_founder_invite', params: {'p_code': code}),
  );
}
