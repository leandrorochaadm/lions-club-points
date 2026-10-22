import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_acceptance_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

/// Legado da migração: usado pelo teste antigo e pelos métodos de convite,
/// cadastro e gestão de acesso até os passos 17–19; apagado no passo 27.
class SupabaseClubRemoteDataSource with RemoteDataSource implements ClubRemoteDataSource {
  const SupabaseClubRemoteDataSource(this._client);

  final SupabaseClient _client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AuthenticationException();
    return id;
  }

  /// O que se sabe de um convite, sem sessão nenhuma.
  ///
  /// A única função do esquema alcançável por visitante anônimo além da leitura
  /// pública — e por necessidade: quem abre o link recebido ainda não tem
  /// conta.
  @override
  Future<InvitePreviewModel> invitePreview(String code) => run(() async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'invite_preview',
      params: {'p_code': code},
    );
    return InvitePreviewModel.fromJson(row);
  });

  /// Se a conta da sessão tem convite de fundador pendente.
  ///
  /// **Devolve `bool`, e não um model.** A função responde `{"pending": true}`
  /// — um booleano. Um DTO para transportá-lo custaria um arquivo e um
  /// `.g.dart` versionado sem converter nada que este `as bool` não converta.
  /// Mesmo caminho de `yearsWithActivity`, que devolve `List<int>`.
  @override
  Future<bool> founderInvite() => run(() async {
    final row = await _client.rpc<Map<String, dynamic>>('my_founder_invite');
    return row['pending'] as bool;
  });

  /// Reivindica o convite para a conta da sessão.
  ///
  /// O cargo vai como texto porque no convite de parceiro ele é ignorado: quem
  /// manda é o convite, e o banco decide. Mandar sempre evita um segundo
  /// caminho de chamada para a diferença de um parâmetro.
  @override
  Future<void> acceptInvite({
    required String code,
    required String firstName,
    required String lastName,
    required String whatsApp,
    String? role,
  }) => run(() async {
    await _client.rpc<void>(
      'accept_invite',
      params: {
        'p_code': code,
        'p_first_name': firstName,
        'p_last_name': lastName,
        'p_whatsapp': whatsApp,
        'p_role': role,
      },
    );
  });

  /// Cadastra o clube, o associado que é o fundador e o acesso dele.
  ///
  /// Uma chamada só, à função `register_club`, e não três escritas seguidas.
  /// O motivo não é economia de rede — é que as três precisam acontecer juntas
  /// ou nenhuma:
  ///
  /// - feitas em separado, o `insert ... returning` do clube é recusado pela
  ///   RLS: a política de leitura exige o vínculo de acesso, que só é criado no
  ///   passo seguinte;
  /// - e uma falha no meio deixaria um clube sem acesso, inalcançável por
  ///   caminho nenhum e ocupando o CNPJ.
  ///
  /// **Sem parâmetro de pessoa.** Nome, cargo e WhatsApp do fundador vêm da
  /// linha do convite que ele reivindicou, e o banco os lê de lá.
  @override
  Future<({ClubModel club, PartnerInviteModel partnerInvite})> register({
    required ClubModel club,
  }) => run(() async {
    final row = await _client.rpc<Map<String, dynamic>>(
      'register_club',
      params: {
        'p_name': club.name,
        'p_city': club.city,
        'p_state': club.state,
        'p_division': club.division,
        'p_district': club.district,
        'p_cnpj': club.cnpj,
        'p_address': club.address,
        'p_slug': club.slug,
      },
    );
    return (
      club: ClubModel.fromJson(row['club']! as Map<String, dynamic>),
      partnerInvite: PartnerInviteModel.fromJson(
        row['partner_invite']! as Map<String, dynamic>,
      ),
    );
  });

  /// Clube da sessão, pelo vínculo do usuário — nunca pelo slug da URL.
  @override
  Future<ClubModel> currentClub() => run(() async {
    final row = await _client.from('club_access').select('club:club_id(*)').eq('auth_user_id', _userId).single();
    return ClubModel.fromJson(row['club'] as Map<String, dynamic>);
  });

  /// Clube pelo endereço público. Slug inexistente e clube bloqueado dão a
  /// mesma resposta.
  @override
  Future<ClubModel> bySlug(String slug) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'public_club',
      params: {'p_slug': slug},
    );
    if (rows.isEmpty) throw const NotFoundException();
    final row = rows.first as Map<String, dynamic>;
    // A função pública devolve só o essencial: nome, id e slug.
    return ClubModel(
      id: row['id'] as String,
      name: row['name'] as String,
      city: '',
      state: '',
      division: '',
      district: '',
      cnpj: '',
      address: '',
      presidentName: '',
      presidentWhatsapp: '',
      secretaryName: '',
      secretaryWhatsapp: '',
      slug: row['slug'] as String,
    );
  });

  @override
  Future<List<int>> yearsWithActivity(String clubId) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'club_years',
      params: {'p_club_id': clubId},
    );
    return rows.cast<Map<String, dynamic>>().map((row) => (row['lions_year'] as num).toInt()).toList();
  });

  @override
  Future<List<int>> publicYearsWithActivity(String slug) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'public_years',
      params: {'p_slug': slug},
    );
    return rows.cast<Map<String, dynamic>>().map((row) => (row['lions_year'] as num).toInt()).toList();
  });

  @override
  Future<YearStatusModel?> yearStatus(String clubId, int year) => run(() async {
    final row = await _client
        .from('lions_year_status')
        .select('closed_at, reopened_at')
        .eq('club_id', clubId)
        .eq('lions_year', year)
        .maybeSingle();
    return row == null ? null : YearStatusModel.fromJson(row);
  });

  @override
  Future<YearStatusModel?> publicYearStatus(String slug, int year) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'public_year_status',
      params: {'p_slug': slug, 'p_year': year},
    );
    if (rows.isEmpty) return null;
    return YearStatusModel.fromJson(rows.first as Map<String, dynamic>);
  });

  @override
  Future<void> closeYear(String clubId, int year) => run(() async {
    await _client.from('lions_year_status').upsert({
      'club_id': clubId,
      'lions_year': year,
      'closed_at': DateTime.now().toIso8601String(),
      'closed_by': _userId,
    });
  });

  @override
  Future<List<Map<String, dynamic>>> accesses(String clubId) => run(() async {
    final rows = await _client
        .from('club_access')
        .select(
          'id, club_id, role, member_id, auth_user_id, '
          'member:member_id(first_name, last_name)',
        )
        .eq('club_id', clubId);
    return rows;
  });

  /// Convite pendente do outro dirigente, ou `null`.
  @override
  Future<PartnerInviteModel?> partnerInvite() => run(() async {
    final row = await _client.rpc<Map<String, dynamic>?>('club_partner_invite');
    return row == null ? null : PartnerInviteModel.fromJson(row);
  });

  @override
  Future<PartnerInviteModel> issuePartnerInvite() => run(() async {
    final row = await _client.rpc<Map<String, dynamic>>('issue_partner_invite');
    return PartnerInviteModel.fromJson(row);
  });

  @override
  Future<void> revokePartnerInvite() => run(() => _client.rpc<void>('revoke_partner_invite'));

  /// Devolve o acesso: a senha volta a ser o login — o WhatsApp da pessoa — e
  /// a conta é remarcada como senha inicial. Devolve esse login.
  ///
  /// Sai por função no banco porque redefinir a senha de outra pessoa exige
  /// privilégio que o aplicativo não tem.
  @override
  Future<String> resetAccess(String role) => run(
    () => _client.rpc<String>('reset_club_access', params: {'p_role': role}),
  );

  @override
  Future<void> transferAccess({
    required String accessId,
    required String memberId,
    required String authUserId,
  }) => run(() async {
    await _client.from('club_access').update({'member_id': memberId, 'auth_user_id': authUserId}).eq('id', accessId);
  });

  @override
  Future<ClubInviteModel?> inviteByCode(String code) => throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<List<ClubInviteModel>> myClaimedInvites() => throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<bool> hasAccess() => throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<void> claimInvite(InviteAcceptancePlan plan) => throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<void> upsertTerm(Term term) => throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<InviteContactModel?> inviteContact(String inviteRecordId) =>
      throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<void> registerClub(ClubRegistrationPlan plan) => throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<List<PartnerInviteModel>> pendingPartnerInvites(String clubId) =>
      throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<void> savePartnerInvite(
    ClubInvite invite, {
    required String createdBy,
    List<String> revokeRecordIds = const [],
  }) => throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<void> revokeInvites(List<String> recordIds, DateTime at) =>
      throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<String> loginOf(String userId) => throw UnsupportedError('PocketBase only; removed in step 27');

  @override
  Future<void> resetPassword({required String userId, required String login}) =>
      throw UnsupportedError('PocketBase only; removed in step 27');
}
