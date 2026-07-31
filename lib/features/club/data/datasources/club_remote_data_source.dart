import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Acesso ao Supabase para clube, acessos e estado do ano.
class ClubRemoteDataSource with RemoteDataSource {
  const ClubRemoteDataSource(this._client);

  final SupabaseClient _client;

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) throw const AuthenticationException();
    return id;
  }

  /// Cadastra o clube, o associado que é o presidente e o acesso dele.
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
  Future<({ClubModel club, bool secretaryAccess})> register({
    required ClubModel club,
    required String presidentFirstName,
    required String presidentLastName,
    required String secretaryFirstName,
    required String secretaryLastName,
    String? secretaryLogin,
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
        'p_president_name': club.presidentName,
        'p_president_whatsapp': club.presidentWhatsapp,
        'p_secretary_name': club.secretaryName,
        'p_secretary_whatsapp': club.secretaryWhatsapp,
        'p_slug': club.slug,
        'p_president_first_name': presidentFirstName,
        'p_president_last_name': presidentLastName,
        'p_secretary_first_name': secretaryFirstName,
        'p_secretary_last_name': secretaryLastName,
        // O e-mail vai montado daqui: quem conhece o domínio interno é a
        // camada de dados, não o banco.
        'p_secretary_email': secretaryLogin == null
            ? null
            : AuthRepository.emailFor(secretaryLogin),
        // A senha inicial é o próprio número.
        'p_secretary_password': secretaryLogin,
      },
    );
    // A função devolve o clube e o desfecho do acesso do secretário — ver
    // `0012_register_club_returns_access.sql`.
    return (
      club: ClubModel.fromJson(row['club']! as Map<String, dynamic>),
      secretaryAccess: row['secretary_access'] as bool? ?? false,
    );
  });

  /// Clube da sessão, pelo vínculo do usuário — nunca pelo slug da URL.
  Future<ClubModel> currentClub() => run(() async {
    final row = await _client
        .from('club_access')
        .select('club:club_id(*)')
        .eq('auth_user_id', _userId)
        .single();
    return ClubModel.fromJson(row['club'] as Map<String, dynamic>);
  });

  /// Clube pelo endereço público. Slug inexistente e clube bloqueado dão a
  /// mesma resposta.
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

  Future<List<int>> yearsWithActivity(String clubId) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'club_years',
      params: {'p_club_id': clubId},
    );
    return rows
        .cast<Map<String, dynamic>>()
        .map((row) => (row['lions_year'] as num).toInt())
        .toList();
  });

  Future<List<int>> publicYearsWithActivity(String slug) => run(() async {
    final rows = await _client.rpc<List<dynamic>>(
      'public_years',
      params: {'p_slug': slug},
    );
    return rows
        .cast<Map<String, dynamic>>()
        .map((row) => (row['lions_year'] as num).toInt())
        .toList();
  });

  Future<YearStatusModel?> yearStatus(String clubId, int year) => run(() async {
    final row = await _client
        .from('lions_year_status')
        .select('closed_at, reopened_at')
        .eq('club_id', clubId)
        .eq('lions_year', year)
        .maybeSingle();
    return row == null ? null : YearStatusModel.fromJson(row);
  });

  Future<YearStatusModel?> publicYearStatus(String slug, int year) =>
      run(() async {
        final rows = await _client.rpc<List<dynamic>>(
          'public_year_status',
          params: {'p_slug': slug, 'p_year': year},
        );
        if (rows.isEmpty) return null;
        return YearStatusModel.fromJson(rows.first as Map<String, dynamic>);
      });

  Future<void> closeYear(String clubId, int year) => run(() async {
    await _client.from('lions_year_status').upsert({
      'club_id': clubId,
      'lions_year': year,
      'closed_at': DateTime.now().toIso8601String(),
      'closed_by': _userId,
    });
  });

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

  Future<void> grantAccess({
    required String clubId,
    required String role,
    required String memberId,
    required String authUserId,
  }) => run(() async {
    await _client.from('club_access').upsert({
      'club_id': clubId,
      'role': role,
      'member_id': memberId,
      'auth_user_id': authUserId,
      'created_by': _userId,
    }, onConflict: 'club_id, role');
  });

  /// Devolve o acesso: a senha volta a ser o login — o WhatsApp da pessoa — e
  /// a conta é remarcada como senha inicial. Devolve esse login.
  ///
  /// Sai por função no banco porque redefinir a senha de outra pessoa exige
  /// privilégio que o aplicativo não tem.
  Future<String> resetAccess(String role) => run(
    () => _client.rpc<String>('reset_club_access', params: {'p_role': role}),
  );

  Future<void> transferAccess({
    required String accessId,
    required String memberId,
    required String authUserId,
  }) => run(() async {
    await _client
        .from('club_access')
        .update({'member_id': memberId, 'auth_user_id': authUserId})
        .eq('id', accessId);
  });
}
