import 'package:lions_club_points/core/data/pb_date.dart';
import 'package:lions_club_points/core/data/pb_public_read.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/data/pb_upsert.dart';
import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/club/data/models/club_registration_bodies.dart';
import 'package:lions_club_points/features/club/data/models/invite_acceptance_bodies.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_acceptance_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';
import 'package:lions_club_points/features/ranking/data/models/public_snapshot_models.dart';
import 'package:lions_club_points/features/ranking/data/models/ranking_models.dart';
import 'package:pocketbase/pocketbase.dart';

/// Leituras do clube, do ano e dos acessos, e o encerramento do ano, no
/// PocketBase.
///
/// O servidor só devolve registros do clube de quem pede (API Rules do passo
/// 01). O clube da sessão vem do vínculo, nunca do slug. A página pública lê o
/// snapshot publicado. O convite é lido por id (= código), e o anônimo só vê
/// convite ainda não usado. O cadastro do clube e a gestão do convite parceiro
/// são batches. A senha do colega é trocada pela regra de gestão de `users`.
class PocketBaseClubRemoteDataSource with RemoteDataSource implements ClubRemoteDataSource {
  const PocketBaseClubRemoteDataSource(
    this._client, {
    required ClubRemoteDataSource Function() legacy,
    DateTime Function() now = DateTime.now,
  }) : _legacy = legacy,
       _now = now;

  /// Resolvido no primeiro uso, para montar o grafo sem exigir o servidor.
  final PocketBase Function() _client;
  final ClubRemoteDataSource Function() _legacy;
  final DateTime Function() _now;

  static const String _memberPath = '${PbExpand.prefix}.${PbFields.member}';
  static const String _statusFields = '${PbFields.closedAt},${PbFields.reopenedAt}';
  static const String _publicYearFields = '${PbFields.club},${PbFields.lionsYear},${PbFields.status}';
  static const String _accessFields =
      '${PbFields.id},${PbFields.club},${PbFields.role},${PbFields.member},${PbFields.user},'
      '$_memberPath.${PbFields.firstName},$_memberPath.${PbFields.lastName}';
  static const String _inviteFields = '${PbFields.id},${PbFields.role},${PbFields.expiresAt},${PbFields.claimedAt}';
  static const String _invitePreviewFields =
      '${PbFields.id},${PbFields.kind},${PbFields.role},${PbFields.club},${PbFields.clubName},'
      '${PbFields.expiresAt},${PbFields.revokedAt},${PbFields.claimedAt},${PbFields.claimedBy},${PbFields.created}';
  static const String _contactFields = '${PbFields.id},${PbFields.firstName},${PbFields.lastName},${PbFields.whatsapp}';
  static final RegExp _inviteIdFormat = RegExp(r'^[a-z0-9]{6}$');
  static const String _newestFirst = '-${PbFields.created}';

  String _userId(PocketBase pb) {
    final id = pb.authStore.record?.id;
    if (id == null || id.isEmpty) throw const AuthenticationException();
    return id;
  }

  @override
  Future<ClubModel> currentClub() => run(() async {
    final pb = _client();
    final page = await pb
        .collection(PbCollections.clubAccess)
        .getList(
          page: 1,
          perPage: 1,
          skipTotal: true,
          filter: pb.filter('${PbFields.user} = {:user}', {'user': _userId(pb)}),
          expand: PbFields.club,
        );
    if (page.items.isEmpty) throw const NotFoundException();
    final clubs = page.items.first.get<List<RecordModel>>('${PbExpand.prefix}.${PbFields.club}', const []);
    if (clubs.isEmpty) throw const NotFoundException();
    return ClubModel.fromRecord(clubs.first);
  });

  @override
  Future<ClubModel> bySlug(String slug) => run(() async {
    final snapshot = await _publicClub(slug);
    if (snapshot == null) throw const NotFoundException();
    // `public_club` não tem slug: o servidor garante que é o da query.
    return ClubModel(
      id: snapshot.clubId,
      name: snapshot.name,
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
      slug: slug,
    );
  });

  @override
  Future<List<int>> yearsWithActivity(String clubId) => run(() async {
    final pb = _client();
    final records = await pb
        .collection(PbCollections.activity)
        .getFullList(
          filter: pb.filter('${PbFields.club} = {:club}', {'club': clubId}),
          fields: PbFields.lionsYear,
        );
    return [for (final record in records) record.get<int>(PbFields.lionsYear)];
  });

  @override
  Future<List<int>> publicYearsWithActivity(String slug) => run(() async {
    final snapshot = await _publicClub(slug);
    return snapshot == null ? <int>[] : snapshot.years;
  });

  @override
  Future<YearStatusModel?> yearStatus(String clubId, int year) => run(() async {
    final pb = _client();
    final page = await pb
        .collection(PbCollections.lionsYearStatus)
        .getList(
          page: 1,
          perPage: 1,
          skipTotal: true,
          filter: pb.filter('${PbFields.club} = {:club} && ${PbFields.lionsYear} = {:year}', {
            'club': clubId,
            'year': year,
          }),
          fields: _statusFields,
        );
    return page.items.isEmpty ? null : YearStatusModel.fromRecord(page.items.first);
  });

  @override
  Future<YearStatusModel?> publicYearStatus(String slug, int year) => run(() async {
    final pb = _client();
    final page = await pb
        .collection(PbCollections.publicYear)
        .getList(
          page: 1,
          perPage: 1,
          skipTotal: true,
          query: PbPublicRead.query(slug),
          filter: PbPublicRead.filter(
            pb,
            slug,
            pb.filter('${PbFields.lionsYear} = {:year}', {'year': year}),
          ),
          fields: _publicYearFields,
        );
    return page.items.isEmpty ? null : PublicYearSnapshotModel.fromRecord(page.items.first).status;
  });

  @override
  Future<void> closeYear(String clubId, int year) => run(() async {
    final pb = _client();
    final userId = _userId(pb);
    await PbUpsert.save(
      pb.collection(PbCollections.lionsYearStatus),
      filter: pb.filter('${PbFields.club} = {:club} && ${PbFields.lionsYear} = {:year}', {
        'club': clubId,
        'year': year,
      }),
      keys: {PbFields.club: clubId, PbFields.lionsYear: year},
      fields: {PbFields.closedAt: PbDate.instant(_now()), PbFields.closedBy: userId},
    );
  });

  @override
  Future<List<Map<String, dynamic>>> accesses(String clubId) => run(() async {
    final pb = _client();
    final records = await pb
        .collection(PbCollections.clubAccess)
        .getFullList(
          filter: pb.filter('${PbFields.club} = {:club}', {'club': clubId}),
          expand: PbFields.member,
          fields: _accessFields,
        );
    return [
      for (final record in records)
        {
          ClubAccessRow.id: record.id,
          ClubAccessRow.clubId: record.get<String>(PbFields.club, ''),
          ClubAccessRow.role: record.get<String>(PbFields.role, ''),
          ClubAccessRow.memberId: record.get<String>(PbFields.member, ''),
          ClubAccessRow.authUserId: record.get<String>(PbFields.user, ''),
          ClubAccessRow.member: _memberName(record),
        },
    ];
  });

  @override
  Future<PartnerInviteModel?> partnerInvite() => run(() async {
    final pb = _client();
    // Sem sessão não há clube, logo não há convite (e a tela não deve falhar).
    final userId = pb.authStore.record?.id;
    if (userId == null || userId.isEmpty) return null;
    final access = await pb
        .collection(PbCollections.clubAccess)
        .getList(
          page: 1,
          perPage: 1,
          skipTotal: true,
          filter: pb.filter('${PbFields.user} = {:user}', {'user': userId}),
          fields: PbFields.club,
        );
    if (access.items.isEmpty) return null;
    final clubId = access.items.first.get<String>(PbFields.club, '');
    // Vencido continua vindo: a tela diz "o convite venceu, emita outro".
    final invites = await pb
        .collection(PbCollections.clubInvite)
        .getList(
          page: 1,
          perPage: 1,
          skipTotal: true,
          filter: pb.filter(
            '${PbFields.club} = {:club} && ${PbFields.kind} = {:kind} && '
            '${PbFields.claimedAt} = "" && ${PbFields.revokedAt} = ""',
            {'club': clubId, 'kind': InviteKind.partner.apiValue},
          ),
          sort: _newestFirst,
          fields: _inviteFields,
        );
    return invites.items.isEmpty ? null : PartnerInviteModel.fromRecord(invites.items.first);
  });

  Future<PublicClubSnapshotModel?> _publicClub(String slug) async {
    final pb = _client();
    final page = await pb
        .collection(PbCollections.publicClub)
        .getList(
          page: 1,
          perPage: 1,
          skipTotal: true,
          query: PbPublicRead.query(slug),
          filter: PbPublicRead.filter(pb, slug),
        );
    return page.items.isEmpty ? null : PublicClubSnapshotModel.fromRecord(page.items.first);
  }

  Map<String, dynamic>? _memberName(RecordModel record) {
    final members = record.get<List<RecordModel>>(_memberPath, const []);
    if (members.isEmpty) return null;
    return {
      ClubAccessRow.firstName: members.first.get<String>(PbFields.firstName, ''),
      ClubAccessRow.lastName: members.first.get<String>(PbFields.lastName, ''),
    };
  }

  @override
  Future<ClubInviteModel?> inviteByCode(String code) => run(() async {
    final id = InviteCode.toRecordId(code);
    // Fora do formato não vai ao servidor: poupa o limite de pedidos.
    if (!_inviteIdFormat.hasMatch(id)) return null;
    final pb = _client();
    final RecordModel record;
    try {
      record = await pb.collection(PbCollections.clubInvite).getOne(id, fields: _invitePreviewFields);
    } on ClientException catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
    return _withFoundedClub(pb, ClubInviteModel.fromRecord(record));
  });

  @override
  Future<List<ClubInviteModel>> myClaimedInvites() => run(() async {
    final pb = _client();
    final userId = pb.authStore.record?.id;
    if (userId == null || userId.isEmpty) return const <ClubInviteModel>[];
    final records = await pb
        .collection(PbCollections.clubInvite)
        .getFullList(
          filter: pb.filter('${PbFields.claimedBy} = {:user}', {'user': userId}),
          sort: _newestFirst,
          fields: _invitePreviewFields,
        );
    return [for (final record in records) await _withFoundedClub(pb, ClubInviteModel.fromRecord(record))];
  });

  /// O convite de fundador fica sem `club`; o clube fundado vem pela relação
  /// `club.founder_invite`.
  Future<ClubInviteModel> _withFoundedClub(PocketBase pb, ClubInviteModel invite) async {
    if (invite.kind != InviteKind.founder.apiValue || invite.claimedAt == null) return invite;
    final page = await pb
        .collection(PbCollections.club)
        .getList(
          page: 1,
          perPage: 1,
          skipTotal: true,
          filter: pb.filter('${PbFields.founderInvite} = {:invite}', {'invite': invite.id}),
          fields: '${PbFields.id},${PbFields.name}',
        );
    if (page.items.isEmpty) return invite;
    final club = page.items.first;
    return invite.withFoundedClub(id: club.id, name: club.get<String>(PbFields.name, ''));
  }

  @override
  Future<bool> hasAccess() => run(() async {
    final pb = _client();
    final page = await pb
        .collection(PbCollections.clubAccess)
        .getList(
          page: 1,
          perPage: 1,
          skipTotal: true,
          filter: pb.filter('${PbFields.user} = {:user}', {'user': _userId(pb)}),
          fields: PbFields.id,
        );
    return page.items.isNotEmpty;
  });

  @override
  Future<void> claimInvite(InviteAcceptancePlan plan) => run(() async {
    final pb = _client();
    final batch = pb.createBatch();
    final inviteId = plan.claimed.recordId;
    batch
        .collection(PbCollections.clubInvite)
        .update(inviteId, body: InviteAcceptanceBodies.claim(plan.claimed, withRole: plan.isFounder));
    batch.collection(PbCollections.clubInviteContact).create(body: InviteAcceptanceBodies.contact(plan.claimed));
    if (!plan.isFounder) {
      final access = plan.access!;
      final member = plan.member!;
      batch
          .collection(PbCollections.clubAccess)
          .create(body: InviteAcceptanceBodies.access(access, inviteRecordId: inviteId));
      batch.collection(PbCollections.member).create(body: InviteAcceptanceBodies.member(member));
      batch
          .collection(PbCollections.clubAccess)
          .update(access.id, body: InviteAcceptanceBodies.accessMember(member.id));
      final club = plan.clubOfficerUpdate!;
      batch.collection(PbCollections.club).update(club.id, body: InviteAcceptanceBodies.clubOfficer(club, access.role));
    }
    await batch.send();
  });

  @override
  Future<InviteContactModel?> inviteContact(String inviteRecordId) => run(() async {
    final pb = _client();
    try {
      final record = await pb
          .collection(PbCollections.clubInviteContact)
          .getOne(inviteRecordId, fields: _contactFields);
      return InviteContactModel.fromRecord(record);
    } on ClientException catch (error) {
      if (error.statusCode == 404) return null;
      rethrow;
    }
  });

  @override
  Future<void> registerClub(ClubRegistrationPlan plan) => run(() async {
    final pb = _client();
    final batch = pb.createBatch();
    final inviteId = plan.founderInvite.recordId;
    batch
        .collection(PbCollections.club)
        .create(body: ClubRegistrationBodies.club(plan.club, founderInviteRecordId: inviteId));
    // Sem `member`: o associado só pode nascer depois do acesso.
    batch
        .collection(PbCollections.clubAccess)
        .create(body: InviteAcceptanceBodies.access(plan.access, inviteRecordId: inviteId));
    batch.collection(PbCollections.member).create(body: InviteAcceptanceBodies.member(plan.founder));
    batch
        .collection(PbCollections.clubAccess)
        .update(plan.access.id, body: InviteAcceptanceBodies.accessMember(plan.founder.id));
    batch.collection(PbCollections.term).create(body: ClubRegistrationBodies.term(plan.term));
    for (final type in plan.defaultTypes) {
      batch.collection(PbCollections.activityType).create(body: ClubRegistrationBodies.activityType(type));
    }
    batch
        .collection(PbCollections.clubInvite)
        .create(
          body: ClubRegistrationBodies.partnerInvite(plan.partnerInvite, createdBy: plan.access.authUserId),
        );
    await batch.send();
  });

  @override
  Future<void> upsertTerm(Term term) => run(() async {
    final pb = _client();
    await PbUpsert.save(
      pb.collection(PbCollections.term),
      filter: pb.filter(
        '${PbFields.club} = {:club} && ${PbFields.lionsYear} = {:year} && ${PbFields.role} = {:role}',
        {'club': term.clubId, 'year': term.year.startYear, 'role': term.role.apiValue},
      ),
      keys: {
        PbFields.club: term.clubId,
        PbFields.lionsYear: term.year.startYear,
        PbFields.role: term.role.apiValue,
      },
      fields: {PbFields.member: term.memberId},
    );
  });

  @override
  Future<InvitePreviewModel> invitePreview(String code) => _legacy().invitePreview(code);

  @override
  Future<bool> founderInvite() => _legacy().founderInvite();

  @override
  Future<void> acceptInvite({
    required String code,
    required String firstName,
    required String lastName,
    required String whatsApp,
    String? role,
  }) => _legacy().acceptInvite(
    code: code,
    firstName: firstName,
    lastName: lastName,
    whatsApp: whatsApp,
    role: role,
  );

  @override
  Future<({ClubModel club, PartnerInviteModel partnerInvite})> register({required ClubModel club}) =>
      _legacy().register(club: club);

  @override
  Future<PartnerInviteModel> issuePartnerInvite() => _legacy().issuePartnerInvite();

  @override
  Future<void> revokePartnerInvite() => _legacy().revokePartnerInvite();

  @override
  Future<String> resetAccess(String role) => _legacy().resetAccess(role);

  @override
  Future<void> transferAccess({
    required String accessId,
    required String memberId,
    required String authUserId,
  }) => run(() async {
    // O dono do acesso não muda na troca de associado, e o servidor recusa
    // `user` no corpo: só o associado vai.
    await _client().collection(PbCollections.clubAccess).update(accessId, body: {PbFields.member: memberId});
  });

  @override
  Future<List<PartnerInviteModel>> pendingPartnerInvites(String clubId) => run(() async {
    final pb = _client();
    final records = await pb
        .collection(PbCollections.clubInvite)
        .getFullList(
          filter: pb.filter(
            '${PbFields.club} = {:club} && ${PbFields.kind} = {:kind} && '
            '${PbFields.claimedAt} = "" && ${PbFields.revokedAt} = ""',
            {'club': clubId, 'kind': InviteKind.partner.apiValue},
          ),
          sort: _newestFirst,
          fields: _inviteFields,
        );
    return [for (final record in records) PartnerInviteModel.fromRecord(record)];
  });

  @override
  Future<void> savePartnerInvite(
    ClubInvite invite, {
    required String createdBy,
    List<String> revokeRecordIds = const [],
  }) => run(() async {
    final batch = _client().createBatch();
    // Revogado no mesmo instante em que o novo nasce.
    final revokedAt = PbDate.instant(invite.createdAt);
    for (final id in revokeRecordIds) {
      batch.collection(PbCollections.clubInvite).update(id, body: {PbFields.revokedAt: revokedAt});
    }
    batch
        .collection(PbCollections.clubInvite)
        .create(body: ClubRegistrationBodies.partnerInvite(invite, createdBy: createdBy));
    await batch.send();
  });

  @override
  Future<void> revokeInvites(List<String> recordIds, DateTime at) => run(() async {
    if (recordIds.isEmpty) return;
    final batch = _client().createBatch();
    final revokedAt = PbDate.instant(at);
    // Só `revoked_at`: a regra do servidor recusa qualquer outro campo.
    for (final id in recordIds) {
      batch.collection(PbCollections.clubInvite).update(id, body: {PbFields.revokedAt: revokedAt});
    }
    await batch.send();
  });

  @override
  Future<String> loginOf(String userId) => run(() async {
    final record = await _client()
        .collection(PbCollections.users)
        .getOne(userId, fields: '${PbFields.id},${PbFields.email}');
    // O login é o WhatsApp, e o e-mail técnico é `<login>@clube.invalid`.
    final email = record.get<String>(PbFields.email, '');
    final at = email.indexOf('@');
    if (at <= 0) throw const NotFoundException();
    return email.substring(0, at);
  });

  @override
  Future<void> resetPassword({required String userId, required String login}) => run(() async {
    // Trocar a senha invalida as sessões abertas da pessoa no servidor. Sem
    // `oldPassword` nem `email`: a regra de gestão do colega exige a flag e
    // recusa trocar o e-mail.
    await _client()
        .collection(PbCollections.users)
        .update(
          userId,
          body: {
            PbFields.password: login,
            PbFields.passwordConfirm: login,
            PbFields.mustChangePassword: true,
          },
        );
  });
}
