import 'package:lions_club_points/core/data/pb_date.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/data/pb_upsert.dart';
import 'package:lions_club_points/core/data/remote_data_source.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/admin/data/models/admin_models.dart';
import 'package:lions_club_points/features/admin/data/models/admin_write_bodies.dart';
import 'package:lions_club_points/features/club/data/models/club_model.dart';
import 'package:lions_club_points/features/club/data/models/club_registration_bodies.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';
import 'package:pocketbase/pocketbase.dart' show PocketBase, RecordModel, ResultList;

/// Acesso ao PocketBase para a área do administrador da plataforma.
///
/// Devolve **models**, nunca entidades: converter é papel do repositório. Não
/// decide nada além da porta de superuser; o servidor não conta nem ordena
/// regra de negócio (a ordem dos convites é do `ListFounderInvites`).
class AdminRemoteDataSource with RemoteDataSource {
  AdminRemoteDataSource(this._client, {DateTime Function() now = DateTime.now}) : _now = now;

  /// Resolvido no primeiro uso, para montar o grafo sem exigir o servidor.
  final PocketBase Function() _client;
  final DateTime Function() _now;

  static const String _clubListFields = '${PbFields.id},${PbFields.name},${PbFields.state},${PbFields.blockedAt}';
  static const String _accessExpand = '${PbFields.user},${PbFields.member}';
  static const String _accessFields =
      '${PbFields.id},${PbFields.role},${PbFields.member},${PbFields.user},'
      '${PbExpand.prefix}.${PbFields.member}.${PbFields.firstName},'
      '${PbExpand.prefix}.${PbFields.member}.${PbFields.lastName},'
      '${PbExpand.prefix}.${PbFields.user}.${PbFields.email}';
  static const String _memberOrder = '${PbFields.firstName},${PbFields.lastName}';
  static const String _newestFirst = '-${PbFields.created}';
  static const String _inviteFields = '${PbFields.id},${PbFields.role},${PbFields.expiresAt},${PbFields.claimedAt}';
  static const String _founderClubFields = '${PbFields.id},${PbFields.name},${PbFields.founderInvite}';

  /// Só a sessão de superuser entra: com a de um dirigente, o servidor
  /// devolveria o clube dele. É a porta da tela; quem protege os dados entre
  /// clubes são as API Rules.
  PocketBase _requireSuperuser() {
    final pb = _client();
    final isSuperuser = pb.authStore.isValid && pb.authStore.record?.collectionName == PbCollections.superusers;
    if (!isSuperuser) throw const PermissionDeniedException();
    return pb;
  }

  /// Clubes da plataforma, com a contagem de associados ativos.
  Future<List<AdminClubModel>> listClubs() => run(() async {
    final pb = _requireSuperuser();
    final clubs = await pb.collection(PbCollections.club).getFullList(sort: PbFields.name, fields: _clubListFields);
    // Sem `skipTotal`: é o `totalItems` que traz a contagem.
    final counts = await Future.wait([
      for (final club in clubs)
        pb
            .collection(PbCollections.member)
            .getList(
              page: 1,
              perPage: 1,
              filter: pb.filter('${PbFields.club} = {:club} && ${PbFields.active} = true', {'club': club.id}),
              fields: PbFields.id,
            ),
    ]);
    return [
      for (var i = 0; i < clubs.length; i++) AdminClubModel.fromRecord(clubs[i], memberCount: counts[i].totalItems),
    ];
  });

  Future<AdminClubDetailModel> clubDetail(String clubId) => run(() async {
    final pb = _requireSuperuser();
    final byClub = pb.filter('${PbFields.club} = {:club}', {'club': clubId});
    final activeByClub = pb.filter('${PbFields.club} = {:club} && ${PbFields.active} = true', {'club': clubId});
    final closedByClub = pb.filter('${PbFields.club} = {:club} && ${PbFields.closedAt} != ""', {'club': clubId});
    final pendingPartner = pb.filter(
      '${PbFields.club} = {:club} && ${PbFields.kind} = {:kind} && '
      '${PbFields.claimedAt} = "" && ${PbFields.revokedAt} = ""',
      {'club': clubId, 'kind': InviteKind.partner.apiValue},
    );

    final results = await Future.wait<Object>([
      pb.collection(PbCollections.club).getOne(clubId),
      pb
          .collection(PbCollections.clubAccess)
          .getFullList(filter: byClub, expand: _accessExpand, sort: PbFields.role, fields: _accessFields),
      pb.collection(PbCollections.member).getFullList(filter: activeByClub, sort: _memberOrder),
      pb
          .collection(PbCollections.lionsYearStatus)
          .getFullList(filter: closedByClub, sort: '-${PbFields.lionsYear}', fields: PbFields.lionsYear),
      pb
          .collection(PbCollections.clubInvite)
          .getList(
            page: 1,
            perPage: 1,
            skipTotal: true,
            filter: pendingPartner,
            sort: _newestFirst,
            fields: _inviteFields,
          ),
    ]);

    final club = results[0] as RecordModel;
    final accesses = results[1] as List<RecordModel>;
    final members = results[2] as List<RecordModel>;
    final statuses = results[3] as List<RecordModel>;
    final invites = (results[4] as ResultList<RecordModel>).items;

    return AdminClubDetailModel(
      club: ClubModel.fromRecord(club),
      // Acesso sem associado só existe no meio do batch de cadastro/aceite.
      accesses: [
        for (final access in accesses)
          if (access.get<String>(PbFields.member, '').isNotEmpty) AdminAccessModel.fromRecord(access),
      ],
      members: members.map(MemberModel.fromRecord).toList(),
      closedYears: [for (final status in statuses) status.get<int>(PbFields.lionsYear)],
      pendingPartnerInvite: invites.isEmpty ? null : PartnerInviteModel.fromRecord(invites.first),
    );
  });

  /// Bloqueia ou desbloqueia o clube.
  Future<void> setBlocked({required String clubId, required bool blocked}) => run(() async {
    final pb = _requireSuperuser();
    await pb
        .collection(PbCollections.club)
        .update(clubId, body: {PbFields.blockedAt: blocked ? PbDate.instant(_now()) : PbDate.empty});
  });

  /// Reabre o ano. Sem registro do ano, não escreve nada.
  Future<void> reopenYear({required String clubId, required LionsYear year}) => run(() async {
    final pb = _requireSuperuser();
    final page = await pb
        .collection(PbCollections.lionsYearStatus)
        .getList(
          page: 1,
          perPage: 1,
          skipTotal: true,
          filter: pb.filter('${PbFields.club} = {:club} && ${PbFields.lionsYear} = {:year}', {
            'club': clubId,
            'year': year.startYear,
          }),
          fields: PbFields.id,
        );
    if (page.items.isEmpty) return;
    await pb
        .collection(PbCollections.lionsYearStatus)
        .update(
          page.items.first.id,
          body: {PbFields.closedAt: PbDate.empty, PbFields.reopenedAt: PbDate.instant(_now())},
        );
  });

  /// Convites de fundação, do mais novo ao mais antigo (a ordem da tela é do
  /// `ListFounderInvites`).
  Future<List<AdminInviteModel>> listFounderInvites() => run(() async {
    final pb = _requireSuperuser();
    final kind = {'kind': InviteKind.founder.apiValue};
    final results = await Future.wait<List<RecordModel>>([
      pb
          .collection(PbCollections.clubInvite)
          .getFullList(filter: pb.filter('${PbFields.kind} = {:kind}', kind), sort: _newestFirst),
      pb
          .collection(PbCollections.clubInviteContact)
          .getFullList(filter: pb.filter('${PbFields.invite}.${PbFields.kind} = {:kind}', kind)),
      pb
          .collection(PbCollections.club)
          .getFullList(filter: '${PbFields.founderInvite} != ""', fields: _founderClubFields),
    ]);
    final contacts = {for (final contact in results[1]) contact.get<String>(PbFields.invite): contact};
    final clubs = {for (final club in results[2]) club.get<String>(PbFields.founderInvite): club};
    return [
      for (final invite in results[0])
        AdminInviteModel.fromRecord(invite, contact: contacts[invite.id], club: clubs[invite.id]),
    ];
  });

  /// Id do superuser logado; só vale depois da porta de [_requireSuperuser].
  String get _superuserId => _client().authStore.record!.id;

  /// Acesso do cargo, ou `null` se vago. [inviteRecordId] é o convite que o
  /// gerou (nulo nos acessos migrados).
  Future<({String id, String? inviteRecordId})?> accessSlot({required String clubId, required ClubRole role}) =>
      run(() async {
        final pb = _requireSuperuser();
        final page = await pb
            .collection(PbCollections.clubAccess)
            .getList(
              page: 1,
              perPage: 1,
              skipTotal: true,
              filter: pb.filter('${PbFields.club} = {:club} && ${PbFields.role} = {:role}', {
                'club': clubId,
                'role': role.apiValue,
              }),
              fields: '${PbFields.id},${PbFields.invite}',
            );
        if (page.items.isEmpty) return null;
        final record = page.items.first;
        final invite = record.get<String>(PbFields.invite, '');
        return (id: record.id, inviteRecordId: invite.isEmpty ? null : invite);
      });

  /// Atualiza ou cria o acesso por `(club, role)`.
  Future<void> saveAccess({
    required String clubId,
    required ClubRole role,
    required String memberId,
    required String authUserId,
  }) => run(() async {
    final pb = _requireSuperuser();
    await PbUpsert.save(
      pb.collection(PbCollections.clubAccess),
      filter: pb.filter('${PbFields.club} = {:club} && ${PbFields.role} = {:role}', {
        'club': clubId,
        'role': role.apiValue,
      }),
      keys: {PbFields.club: clubId, PbFields.role: role.apiValue},
      fields: AdminWriteBodies.accessFields(memberId: memberId, authUserId: authUserId, createdBy: _superuserId),
    );
  });

  /// Ids dos convites parceiros do clube e cargo, reivindicados e não revogados.
  Future<List<String>> claimedInviteRecordIds({required String clubId, required ClubRole role}) => run(() async {
    final pb = _requireSuperuser();
    final records = await pb
        .collection(PbCollections.clubInvite)
        .getFullList(
          filter: pb.filter(
            '${PbFields.club} = {:club} && ${PbFields.kind} = {:kind} && ${PbFields.role} = {:role} && '
            '${PbFields.claimedAt} != "" && ${PbFields.revokedAt} = ""',
            {'club': clubId, 'kind': InviteKind.partner.apiValue, 'role': role.apiValue},
          ),
          fields: PbFields.id,
        );
    return [for (final record in records) record.id];
  });

  /// Num batch: apaga o acesso e revoga o convite dele e os de
  /// [alsoRevokeRecordIds].
  Future<void> removeAccess({
    required String accessId,
    String? inviteRecordId,
    List<String> alsoRevokeRecordIds = const [],
    required DateTime at,
  }) => run(() async {
    final pb = _requireSuperuser();
    final revokedAt = PbDate.instant(at);
    final batch = pb.createBatch();
    batch.collection(PbCollections.clubAccess).delete(accessId);
    final ids = <String>{?inviteRecordId, ...alsoRevokeRecordIds};
    for (final id in ids) {
      batch.collection(PbCollections.clubInvite).update(id, body: {PbFields.revokedAt: revokedAt});
    }
    await batch.send();
  });

  /// Atualiza ou cria o mandato por `(club, lions_year, role)`.
  Future<void> upsertTerm(Term term) => run(() async {
    final pb = _requireSuperuser();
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

  /// Convites parceiros do clube sem dono e sem revogação, vencidos inclusos.
  Future<List<PartnerInviteModel>> pendingPartnerInvites(String clubId) => run(() async {
    final pb = _requireSuperuser();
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
    return records.map(PartnerInviteModel.fromRecord).toList();
  });

  /// Num batch: revoga os pendentes e cria o convite novo.
  Future<void> savePartnerInvite(ClubInvite invite, {List<String> revokeRecordIds = const []}) => run(() async {
    final pb = _requireSuperuser();
    final createdBy = _superuserId;
    final batch = pb.createBatch();
    for (final id in revokeRecordIds) {
      batch
          .collection(PbCollections.clubInvite)
          .update(id, body: {PbFields.revokedAt: PbDate.instant(invite.createdAt)});
    }
    batch
        .collection(PbCollections.clubInvite)
        .create(body: ClubRegistrationBodies.partnerInvite(invite, createdBy: createdBy));
    await batch.send();
  });

  /// Cria o convite de fundação.
  Future<void> createFounderInvite(ClubInvite invite) => run(() async {
    final pb = _requireSuperuser();
    await pb
        .collection(PbCollections.clubInvite)
        .create(body: AdminWriteBodies.founderInvite(invite, createdBy: _superuserId));
  });

  /// Convite pelo código, ou `null` se não existe. Busca por filtro para o
  /// código inexistente não virar 404.
  Future<ClubInviteModel?> inviteByCode(String code) => run(() async {
    final pb = _requireSuperuser();
    final page = await pb
        .collection(PbCollections.clubInvite)
        .getList(
          page: 1,
          perPage: 1,
          skipTotal: true,
          filter: pb.filter('${PbFields.id} = {:id}', {'id': InviteCode.toRecordId(code)}),
        );
    return page.items.isEmpty ? null : ClubInviteModel.fromRecord(page.items.first);
  });

  /// Revoga os convites num batch; lista vazia não faz pedido.
  Future<void> revokeInvites(List<String> recordIds, DateTime at) => run(() async {
    final pb = _requireSuperuser();
    if (recordIds.isEmpty) return;
    final batch = pb.createBatch();
    for (final id in recordIds) {
      batch.collection(PbCollections.clubInvite).update(id, body: {PbFields.revokedAt: PbDate.instant(at)});
    }
    await batch.send();
  });
}
