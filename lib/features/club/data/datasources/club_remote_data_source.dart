import 'package:lions_club_points/features/club/data/datasources/supabase_club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_acceptance_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

/// Chaves da linha de acesso que o repositório lê (formato legado mantido pela
/// ponte). Existe só porque `accesses` devolve `Map`.
abstract final class ClubAccessRow {
  static const String id = 'id';
  static const String clubId = 'club_id';
  static const String role = 'role';
  static const String memberId = 'member_id';
  static const String authUserId = 'auth_user_id';
  static const String member = 'member';
  static const String firstName = 'first_name';
  static const String lastName = 'last_name';
}

/// Acesso ao servidor para clube, acessos e estado do ano.
abstract interface class ClubRemoteDataSource {
  /// Legado da migração: nada em produção usa; fica enquanto testes antigos dependem disto.
  factory ClubRemoteDataSource(SupabaseClient client) = SupabaseClubRemoteDataSource;

  /// O que se sabe de um convite, sem sessão nenhuma.
  Future<InvitePreviewModel> invitePreview(String code);

  /// Se a conta da sessão tem convite de fundador pendente.
  Future<bool> founderInvite();

  /// Reivindica o convite para a conta da sessão.
  Future<void> acceptInvite({
    required String code,
    required String firstName,
    required String lastName,
    required String whatsApp,
    String? role,
  });

  /// Convite pelo código, ou `null` se não existe ou o servidor não o mostra.
  Future<ClubInviteModel?> inviteByCode(String code);

  /// Convites reivindicados pela conta da sessão; sem sessão, lista vazia.
  Future<List<ClubInviteModel>> myClaimedInvites();

  /// Se a conta da sessão já é dirigente de algum clube.
  Future<bool> hasAccess();

  /// Envia o aceite num batch, na ordem fixa do plano.
  Future<void> claimInvite(InviteAcceptancePlan plan);

  /// Atualiza ou cria o mandato por (clube, ano, cargo).
  Future<void> upsertTerm(Term term);

  /// Contato (nome e WhatsApp) de quem aceitou o convite, ou `null` se não há.
  Future<InviteContactModel?> inviteContact(String inviteRecordId);

  /// Envia o cadastro do clube num batch único, na ordem fixa do plano.
  Future<void> registerClub(ClubRegistrationPlan plan);

  /// Cadastra o clube, o associado fundador e o acesso dele.
  Future<({ClubModel club, PartnerInviteModel partnerInvite})> register({required ClubModel club});

  /// Clube da sessão, pelo vínculo do usuário — nunca pelo slug da URL.
  Future<ClubModel> currentClub();

  /// Clube pelo endereço público. Slug inexistente e clube bloqueado dão a
  /// mesma resposta.
  Future<ClubModel> bySlug(String slug);

  /// Anos com atividade do clube, com repetidos e sem ordem.
  Future<List<int>> yearsWithActivity(String clubId);

  /// Anos com atividade da página pública.
  Future<List<int>> publicYearsWithActivity(String slug);

  /// Estado do ano, ou `null` se não há registro.
  Future<YearStatusModel?> yearStatus(String clubId, int year);

  /// Estado do ano na página pública, ou `null`.
  Future<YearStatusModel?> publicYearStatus(String slug, int year);

  /// Encerra o ano.
  Future<void> closeYear(String clubId, int year);

  /// Acessos do clube, como linhas de [ClubAccessRow].
  Future<List<Map<String, dynamic>>> accesses(String clubId);

  /// Convite pendente do outro dirigente, ou `null`.
  Future<PartnerInviteModel?> partnerInvite();

  /// Emite o convite do outro dirigente.
  Future<PartnerInviteModel> issuePartnerInvite();

  /// Revoga o convite pendente do outro dirigente.
  Future<void> revokePartnerInvite();

  /// Devolve o acesso: a senha volta a ser o login. Devolve esse login.
  Future<String> resetAccess(String role);

  /// Passa o acesso para outro associado.
  Future<void> transferAccess({
    required String accessId,
    required String memberId,
    required String authUserId,
  });

  /// Convites de parceiro não reivindicados e não revogados do clube, vencidos
  /// inclusos, do mais novo ao mais antigo.
  Future<List<PartnerInviteModel>> pendingPartnerInvites(String clubId);

  /// Grava o convite e revoga os registros de [revokeRecordIds] num batch.
  Future<void> savePartnerInvite(
    ClubInvite invite, {
    required String createdBy,
    List<String> revokeRecordIds = const [],
  });

  /// Revoga os convites em [at]. Lista vazia não faz pedido.
  Future<void> revokeInvites(List<String> recordIds, DateTime at);

  /// Login da conta: o texto do e-mail antes do `@`.
  Future<String> loginOf(String userId);

  /// A senha vira o [login] e a conta é remarcada como senha inicial.
  Future<void> resetPassword({required String userId, required String login});
}
