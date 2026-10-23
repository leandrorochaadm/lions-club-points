import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_acceptance_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

class ClubRepositoryImpl implements ClubRepository, InviteRepository {
  const ClubRepositoryImpl(this._remote);

  final ClubRemoteDataSource _remote;

  @override
  Future<Result<ClubInvite?>> inviteByCode(String code) =>
      guard(() async => (await _remote.inviteByCode(code))?.toEntity());

  @override
  Future<Result<List<ClubInvite>>> myClaimedInvites() =>
      guard(() async => (await _remote.myClaimedInvites()).map((m) => m.toEntity()).toList());

  @override
  Future<Result<bool>> hasAccess() => guard(() => _remote.hasAccess());

  /// Convite usado, revogado ou vencido entre a prévia e o envio, ou cargo já
  /// ocupado, dão a mesma resposta: o convite não serve mais.
  @override
  Future<Result<void>> claimInvite(InviteAcceptancePlan plan) => guard(
    () => _remote.claimInvite(plan),
    onDuplicate: (_) => const InvalidInvite(),
    onNotFound: () => const InvalidInvite(),
  );

  @override
  Future<Result<void>> upsertTerm(Term term) => guard(() => _remote.upsertTerm(term));

  @override
  Future<Result<ClubInvite>> withContact(ClubInvite invite) =>
      guard(() async => (await _remote.inviteContact(invite.recordId))?.applyTo(invite) ?? invite);

  @override
  Future<Result<ClubRegistration>> registerClub(ClubRegistrationPlan plan) => guard(
    () async {
      await _remote.registerClub(plan);
      final partner = plan.partnerInvite;
      return ClubRegistration(
        club: plan.club,
        partnerInvite: PartnerInvite(code: partner.code, role: partner.role!, expiresAt: partner.expiresAt),
      );
    },
    onDuplicate: _registrationDuplicate,
  );

  /// CNPJ repetido avisa que o clube já está na plataforma, sem revelar quem é.
  /// Qualquer outra coluna única (ex.: o slug) sai genérica, e de propósito:
  /// dizer qual dado colidiu confirmaria a existência de um cadastro alheio.
  static Failure _registrationDuplicate(String? field) => switch (field) {
    PbFields.cnpj => const Duplicate(S.clubAlreadyRegistered, field: ClubDraftFields.cnpj),
    PbFields.id => const Duplicate(S.registerClubFailed, field: InviteCode.takenField),
    // O mesmo convite já fundou um clube (ex.: segunda aba).
    PbFields.founderInvite || PbFields.invite => const InvalidInvite(),
    _ => const Duplicate(S.registerClubFailed),
  };

  @override
  Future<Result<InvitePreview>> invitePreview(String code) =>
      guard(() async => (await _remote.invitePreview(code)).toEntity());

  /// A entidade é montada aqui, e não no datasource: a conversão do que veio
  /// da rede em modelo de domínio é trabalho desta camada.
  @override
  Future<Result<FounderInvite>> founderInvite() =>
      guard(() async => FounderInvite(pending: await _remote.founderInvite()));

  @override
  Future<Result<void>> acceptInvite(InviteSignUp draft) {
    // O banco guarda nome e sobrenome separados. A separação já foi conferida
    // pelo domínio, em `InviteSignUp.problem`; aqui é só transporte.
    final name = Member.splitFullName(draft.fullName);
    return guard(
      () => _remote.acceptInvite(
        code: draft.code,
        firstName: name?.firstName ?? draft.fullName.trim(),
        lastName: name?.lastName ?? '',
        whatsApp: draft.login,
        role: draft.role?.apiValue,
      ),
      // Nome completo que já existe no clube. A mensagem pede a conferência do
      // nome **sem** dizer de quem é o que já está lá: confirmar o nome do
      // outro dirigente a quem está preenchendo um formulário entregaria dado
      // de terceiro. Aponta o campo, que é onde se corrige.
      onDuplicate: (_) => const Duplicate(
        S.inviteNameTaken,
        field: InviteSignUpFields.fullName,
      ),
    );
  }

  @override
  Future<Result<ClubRegistration>> register({
    required ClubDraft draft,
    required String slug,
  }) => guard(
    () async {
      final created = await _remote.register(
        club: ClubModel.fromDraft(draft, slug),
      );
      return ClubRegistration(
        club: created.club.toEntity(),
        partnerInvite: created.partnerInvite.toEntity(),
      );
    },
    // CNPJ repetido avisa que o clube já está na plataforma e orienta a
    // procurar quem tem o acesso dentro do próprio clube — sem revelar quem
    // é.
    //
    // **Qualquer outra coluna única sai genérica, e de propósito.** O slug
    // também é único, e dizer qual dado colidiu confirmaria a existência de
    // um cadastro alheio a quem só está preenchendo um formulário. Sem
    // `field`, a mensagem vai para a faixa em vez de marcar um campo que a
    // pessoa não tem como corrigir.
    onDuplicate: (field) => field == 'cnpj'
        ? const Duplicate(S.clubAlreadyRegistered, field: 'cnpj')
        : const Duplicate(S.registerClubFailed),
  );

  @override
  Future<Result<Club>> currentClub() => guard(
    () async => (await _remote.currentClub()).toEntity(),
    // Uma sessão sem clube quase sempre é o cadastro interrompido no meio: a
    // conta nasceu, o clube não, e "não encontramos o seu clube" não diria a
    // essa pessoa o que fazer.
    notFoundLabel: 'o seu clube',
    onNotFound: () => const NoClubForAccount(),
  );

  @override
  Future<Result<Club>> bySlug(String slug) => guard(
    () async => (await _remote.bySlug(slug)).toEntity(),
    notFoundLabel: 'este clube',
  );

  @override
  Future<Result<List<LionsYear>>> yearsWithActivity(String clubId) => guard(
    () async => LionsYear.distinctDescending(await _remote.yearsWithActivity(clubId)),
  );

  @override
  Future<Result<List<LionsYear>>> publicYearsWithActivity(String slug) => guard(
    () async => LionsYear.distinctDescending(await _remote.publicYearsWithActivity(slug)),
    notFoundLabel: 'este clube',
  );

  @override
  Future<Result<YearStatus>> yearStatus(String clubId, LionsYear year) => guard(() async {
    final row = await _remote.yearStatus(clubId, year.startYear);
    // Ano sem registro é ano aberto: a ausência de linha não é falta de
    // dado, é o estado inicial.
    if (row == null) return YearStatus.open(year);
    return YearStatus(
      year: year,
      closedAt: row.closedAt,
      reopenedAt: row.reopenedAt,
    );
  });

  @override
  Future<Result<YearStatus>> publicYearStatus(String slug, LionsYear year) => guard(() async {
    final row = await _remote.publicYearStatus(slug, year.startYear);
    if (row == null) return YearStatus.open(year);
    return YearStatus(
      year: year,
      closedAt: row.closedAt,
      reopenedAt: row.reopenedAt,
    );
  }, notFoundLabel: 'este clube');

  @override
  Future<Result<void>> closeYear(String clubId, LionsYear year) =>
      guard(() => _remote.closeYear(clubId, year.startYear), year: year.label);
}

class ClubAccessRepositoryImpl implements ClubAccessRepository, AccessManagementRepository {
  const ClubAccessRepositoryImpl(this._remote);

  final ClubRemoteDataSource _remote;

  @override
  Future<Result<List<ClubAccess>>> list(String clubId) => guard(() async {
    final rows = await _remote.accesses(clubId);
    return rows.map(_toEntity).toList();
  });

  @override
  Future<Result<PartnerInvite?>> partnerInvite() => guard(() async => (await _remote.partnerInvite())?.toEntity());

  @override
  Future<Result<PartnerInvite>> issuePartnerInvite() =>
      guard(() async => (await _remote.issuePartnerInvite()).toEntity());

  @override
  Future<Result<void>> revokePartnerInvite() => guard(() => _remote.revokePartnerInvite());

  @override
  Future<Result<void>> transfer({
    required String accessId,
    required String memberId,
    required String authUserId,
  }) => guard(
    () => _remote.transferAccess(
      accessId: accessId,
      memberId: memberId,
      authUserId: authUserId,
    ),
  );

  @override
  Future<Result<String>> resetAccess(ClubRole role) => guard(
    () => _remote.resetAccess(role.apiValue),
    notFoundLabel: 'esse acesso',
  );

  @override
  Future<Result<List<PartnerInvite>>> pendingPartnerInvites(String clubId) =>
      guard(() async => (await _remote.pendingPartnerInvites(clubId)).map((m) => m.toEntity()).toList());

  /// Convite reivindicado entre a leitura e o envio responde 404 dentro do
  /// batch, e o lote inteiro é desfeito.
  @override
  Future<Result<void>> savePartnerInvite(
    ClubInvite invite, {
    required String createdBy,
    List<PartnerInvite> revoke = const [],
  }) => guard(
    () => _remote.savePartnerInvite(
      invite,
      createdBy: createdBy,
      revokeRecordIds: [for (final r in revoke) InviteCode.toRecordId(r.code)],
    ),
    notFoundLabel: 'o convite pendente',
    onDuplicate: _inviteDuplicate,
  );

  /// Código repetido: o caso de uso sorteia outro. A mensagem nunca chega à
  /// tela; esgotadas as tentativas, a tela recebe `UnexpectedFailure`.
  static Failure _inviteDuplicate(String? field) => switch (field) {
    PbFields.id => const Duplicate(S.registerClubFailed, field: InviteCode.takenField),
    _ => const UnexpectedFailure(),
  };

  /// Mesmo cuidado do [savePartnerInvite]: convite reivindicado no meio do
  /// caminho responde 404 e o lote inteiro é desfeito.
  @override
  Future<Result<void>> revokeInvites(
    List<PartnerInvite> invites, {
    required DateTime at,
  }) => guard(
    () => _remote.revokeInvites([for (final i in invites) InviteCode.toRecordId(i.code)], at),
    notFoundLabel: 'o convite pendente',
  );

  @override
  Future<Result<void>> upsertTerm(Term term) => guard(() => _remote.upsertTerm(term));

  @override
  Future<Result<String>> loginOf(String userId) => guard(() => _remote.loginOf(userId), notFoundLabel: 'esse acesso');

  @override
  Future<Result<void>> resetPassword({
    required String userId,
    required String login,
  }) => guard(
    () => _remote.resetPassword(userId: userId, login: login),
    notFoundLabel: 'esse acesso',
  );

  ClubAccess _toEntity(Map<String, dynamic> row) {
    final member = row[ClubAccessRow.member] as Map<String, dynamic>?;
    return ClubAccess(
      id: row[ClubAccessRow.id] as String,
      clubId: row[ClubAccessRow.clubId] as String,
      role: ClubRole.fromApi(row[ClubAccessRow.role] as String),
      memberId: row[ClubAccessRow.memberId] as String,
      memberName: member == null ? '' : '${member[ClubAccessRow.firstName]} ${member[ClubAccessRow.lastName]}',
      authUserId: row[ClubAccessRow.authUserId] as String,
    );
  }
}
