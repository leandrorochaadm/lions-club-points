import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/demo/demo_store.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/domain/repositories/admin_repository.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_entry.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_reason.dart';
import 'package:lions_club_points/features/bonus/domain/repositories/bonus_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';

// Repositórios de demonstração, servidos por `DemoStore` em vez do Supabase.
//
// Ocupam exatamente o lugar de `data/`: implementam as mesmas interfaces de
// `domain/`, devolvem `Result` com `Failure` tipada e não decidem nada de
// negócio. As telas, os providers e os usecases são os de produção, sem uma
// linha de diferença — é isto que faz a demonstração valer como conferência
// visual.

/// Espera curta, só para os estados de carregamento aparecerem na tela.
Future<void> _latency() => Future<void>.delayed(const Duration(milliseconds: 250));

/// Sucesso após a espera.
Future<Result<T>> _ok<T>(T value) async {
  await _latency();
  return Result<T>.success(value);
}

/// Falha após a espera.
Future<Result<T>> _fail<T>(Failure failure) async {
  await _latency();
  return Result<T>.failure(failure);
}

/// Convite fixo da vitrine. Código estável de propósito: na demonstração não há
/// banco para gerar um, e um valor aleatório mudaria a cada recarga.
const PartnerInvite _demoInvite = PartnerInvite(
  code: 'LIONS-DEMO01',
  role: ClubRole.secretary,
);

class DemoClubRepository implements ClubRepository {
  DemoClubRepository(this._store);

  final DemoStore _store;

  /// Prévia sempre válida, do tipo fundador: é o caminho feliz que a vitrine
  /// mostra, e o único em que há formulário para ver.
  @override
  Future<Result<InvitePreview>> invitePreview(String code) => _ok(
    const InvitePreview(status: InviteStatus.valid, kind: InviteKind.founder),
  );

  @override
  Future<Result<void>> acceptInvite(InviteSignUp draft) => _ok<void>(null);

  /// Sempre com convite em mãos: sem isto a vitrine mostraria o portão em vez
  /// do formulário de cadastro, e é o formulário que se quer demonstrar.
  @override
  Future<Result<FounderInvite>> founderInvite() => _ok(const FounderInvite(pending: true));

  @override
  Future<Result<ClubRegistration>> register({
    required ClubDraft draft,
    required String slug,
  }) async {
    final club = Club(
      id: _store.nextId('clube'),
      name: draft.name,
      city: draft.city,
      state: draft.state,
      division: draft.division,
      district: draft.district,
      cnpj: draft.cnpj,
      address: draft.address,
      // O fundador da vitrine é o presidente; o outro cargo fica para o
      // convite, como no aplicativo de verdade.
      presidentName: 'Maria Silva',
      presidentWhatsApp: '69999990001',
      secretaryName: '',
      secretaryWhatsApp: '',
      slug: slug,
    );
    _store.club = club;
    return _ok(ClubRegistration(club: club, partnerInvite: _demoInvite));
  }

  @override
  Future<Result<Club>> currentClub() => _ok(_store.club);

  @override
  Future<Result<Club>> bySlug(String slug) {
    // Slug inexistente e clube bloqueado respondem igual: o ranking sai do ar
    // sem revelar nada.
    if (slug != _store.club.slug || _store.club.isBlocked) {
      return _fail(const NotFound('este clube'));
    }
    return _ok(_store.club);
  }

  @override
  Future<Result<List<LionsYear>>> yearsWithActivity(String clubId) => _ok(_store.yearsWithActivity());

  @override
  Future<Result<List<LionsYear>>> publicYearsWithActivity(String slug) => _ok(_store.yearsWithActivity());

  @override
  Future<Result<YearStatus>> yearStatus(String clubId, LionsYear year) => _ok(_store.statusOf(year));

  @override
  Future<Result<YearStatus>> publicYearStatus(String slug, LionsYear year) => _ok(_store.statusOf(year));

  @override
  Future<Result<void>> closeYear(String clubId, LionsYear year) {
    if (_store.statusOf(year).isClosed) {
      return _fail<void>(YearClosed(year.label));
    }
    _store.yearStatuses[year.startYear] = YearStatus(
      year: year,
      closedAt: DateTime.now(),
    );
    return _ok<void>(null);
  }
}

class DemoClubAccessRepository implements ClubAccessRepository {
  DemoClubAccessRepository(this._store);

  final DemoStore _store;

  @override
  Future<Result<List<ClubAccess>>> list(String clubId) => _ok(List<ClubAccess>.unmodifiable(_store.accesses));

  @override
  Future<Result<PartnerInvite?>> partnerInvite() => _ok<PartnerInvite?>(_store.partnerInvite);

  @override
  Future<Result<PartnerInvite>> issuePartnerInvite() {
    _store.partnerInvite = _demoInvite;
    return _ok(_demoInvite);
  }

  @override
  Future<Result<void>> revokePartnerInvite() {
    _store.partnerInvite = null;
    return _ok<void>(null);
  }

  @override
  Future<Result<void>> transfer({
    required String accessId,
    required String memberId,
    required String authUserId,
  }) {
    final index = _store.accesses.indexWhere((access) => access.id == accessId);
    if (index < 0) return _fail<void>(const NotFound('este acesso'));
    final member = _store.memberById(memberId);
    if (member == null) return _fail<void>(const NotFound('o associado'));

    _store.accesses[index] = _store.accesses[index].copyWith(
      memberId: memberId,
      memberName: member.fullName,
      authUserId: authUserId,
      identity: authUserId,
    );
    _store.terms.putIfAbsent(LionsYear.fromDate(DateTime.now()).startYear, () => {}).add(memberId);
    return _ok<void>(null);
  }

  /// Na demonstração o acesso nunca se perde: devolve o login de sempre.
  @override
  Future<Result<String>> resetAccess(ClubRole role) => _ok<String>('69999990002');
}

class DemoMemberRepository implements MemberRepository {
  DemoMemberRepository(this._store);

  final DemoStore _store;

  @override
  Future<Result<List<Member>>> list(String clubId) => _ok(List<Member>.unmodifiable(_store.members));

  @override
  Future<Result<Member>> add({
    required String clubId,
    required String firstName,
    required String lastName,
  }) {
    if (_isDuplicate(firstName, lastName)) {
      return _fail(
        const Duplicate(
          'Já existe um associado com este nome.',
          field: 'firstName',
        ),
      );
    }
    final member = Member(
      id: _store.nextId('associado'),
      clubId: clubId,
      firstName: firstName,
      lastName: lastName,
    );
    _store.members.add(member);
    return _ok(member);
  }

  @override
  Future<Result<List<Member>>> addMany({
    required String clubId,
    required List<({String firstName, String lastName})> names,
  }) {
    final added = [
      for (final name in names)
        if (!_isDuplicate(name.firstName, name.lastName))
          Member(
            id: _store.nextId('associado'),
            clubId: clubId,
            firstName: name.firstName,
            lastName: name.lastName,
          ),
    ];
    _store.members.addAll(added);
    return _ok(added);
  }

  @override
  Future<Result<Member>> rename({
    required String memberId,
    required String firstName,
    required String lastName,
  }) {
    final index = _store.members.indexWhere((member) => member.id == memberId);
    if (index < 0) return _fail(const NotFound('o associado'));
    final renamed = _store.members[index].copyWith(
      firstName: firstName,
      lastName: lastName,
    );
    _store.members[index] = renamed;
    return _ok(renamed);
  }

  @override
  Future<Result<void>> setActive({
    required String memberId,
    required bool active,
  }) {
    final index = _store.members.indexWhere((member) => member.id == memberId);
    if (index < 0) return _fail<void>(const NotFound('o associado'));
    _store.members[index] = _store.members[index].copyWith(active: active);
    return _ok<void>(null);
  }

  bool _isDuplicate(String firstName, String lastName) => _store.members.any(
    (member) =>
        member.firstName.toLowerCase() == firstName.toLowerCase() &&
        member.lastName.toLowerCase() == lastName.toLowerCase(),
  );
}

class DemoActivityTypeRepository implements ActivityTypeRepository {
  DemoActivityTypeRepository(this._store);

  final DemoStore _store;

  @override
  Future<Result<List<ActivityType>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) => _ok(
    _store.activityTypes.where((type) => !onlyOffered || type.isOffered).toList()
      ..sort((a, b) => a.name.compareTo(b.name)),
  );

  @override
  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
  }) {
    if (_store.activityTypes.any(
      (type) => type.name.toLowerCase() == name.toLowerCase(),
    )) {
      return _fail(
        const Duplicate('Já existe um tipo com este nome.', field: 'name'),
      );
    }
    final type = ActivityType(
      id: _store.nextId('tipo'),
      clubId: clubId,
      name: name,
      defaultPoints: defaultPoints,
    );
    _store.activityTypes.add(type);
    return _ok(type);
  }

  @override
  Future<Result<ActivityType>> update({
    required String id,
    required String name,
    required int defaultPoints,
  }) {
    final index = _store.activityTypes.indexWhere((type) => type.id == id);
    if (index < 0) return _fail(const NotFound('este tipo'));
    final updated = _store.activityTypes[index].copyWith(
      name: name,
      defaultPoints: defaultPoints,
    );
    _store.activityTypes[index] = updated;
    return _ok(updated);
  }

  @override
  Future<Result<void>> archive(String id) {
    final index = _store.activityTypes.indexWhere((type) => type.id == id);
    if (index < 0) return _fail<void>(const NotFound('este tipo'));
    _store.activityTypes[index] = _store.activityTypes[index].copyWith(
      archivedAt: DateTime.now(),
    );
    return _ok<void>(null);
  }
}

class DemoActivityRepository implements ActivityRepository {
  DemoActivityRepository(this._store);

  final DemoStore _store;

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) => _ok(_store.activitiesOfYear(year));

  @override
  Future<Result<Activity>> byId(String id) {
    final activity = _store.activityById(id);
    if (activity == null) return _fail(const NotFound('a atividade'));
    return _ok(activity);
  }

  @override
  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
  }) {
    final closed = _closedYearOf(date);
    if (closed != null) return _fail(closed);

    final type = _store.activityTypes.where((type) => type.id == activityTypeId).firstOrNull;
    if (type == null) return _fail(const NotFound('este tipo de atividade'));

    final activity = Activity(
      id: _store.nextId('atividade'),
      clubId: clubId,
      activityTypeId: activityTypeId,
      typeName: type.name,
      name: name,
      date: date,
      points: points,
    );
    _store.activities.add(activity);
    _store.attendance[activity.id] = {};
    return _ok(activity);
  }

  @override
  Future<Result<Activity>> update({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
  }) {
    final index = _store.activities.indexWhere((activity) => activity.id == id);
    if (index < 0) return _fail(const NotFound('a atividade'));

    final closed = _closedYearOf(date);
    if (closed != null) return _fail(closed);

    final type = _store.activityTypes.where((type) => type.id == activityTypeId).firstOrNull;
    if (type == null) return _fail(const NotFound('este tipo de atividade'));

    final updated = _store.activities[index].copyWith(
      activityTypeId: activityTypeId,
      typeName: type.name,
      name: name,
      date: date,
      points: points,
    );
    _store.activities[index] = updated;
    return _ok(updated);
  }

  @override
  Future<Result<void>> cancel(String id) {
    final index = _store.activities.indexWhere((activity) => activity.id == id);
    if (index < 0) return _fail<void>(const NotFound('a atividade'));

    final activity = _store.activities[index];
    final closed = _closedYearOf(activity.date);
    if (closed != null) return _fail<void>(closed);

    // Cancelar retira os pontos de todos os presentes: aqui isto é consequência
    // de `isCanceled`, que o extrato e a pontuação já consultam. No banco, o
    // gatilho faz o mesmo.
    _store.activities[index] = activity.copyWith(canceledAt: DateTime.now());
    return _ok<void>(null);
  }

  @override
  Future<Result<Set<String>>> attendanceOf(String activityId) =>
      _ok(Set<String>.of(_store.attendance[activityId] ?? const {}));

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) {
    final activity = _store.activityById(activityId);
    if (activity == null) return _fail<void>(const NotFound('a atividade'));

    final closed = _closedYearOf(activity.date);
    if (closed != null) return _fail<void>(closed);

    // A sala inteira de uma vez: substitui a marcação anterior, nunca metade.
    _store.attendance[activityId] = Set<String>.of(presentMemberIds);
    return _ok<void>(null);
  }

  /// [YearClosed] quando a data cai num ano encerrado — a mesma trava que a RLS
  /// aplica no banco.
  Failure? _closedYearOf(DateTime date) {
    final year = LionsYear.fromDate(date);
    return _store.statusOf(year).blocksWriting ? YearClosed(year.label) : null;
  }
}

class DemoBonusReasonRepository implements BonusReasonRepository {
  DemoBonusReasonRepository(this._store);

  final DemoStore _store;

  @override
  Future<Result<List<BonusReason>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) => _ok(
    _store.bonusReasons.where((reason) => !onlyOffered || reason.isOffered).toList()
      ..sort((a, b) => a.name.compareTo(b.name)),
  );

  @override
  Future<Result<BonusReason>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
  }) {
    if (_store.bonusReasons.any(
      (reason) => reason.name.toLowerCase() == name.toLowerCase(),
    )) {
      return _fail(
        const Duplicate('Já existe um motivo com este nome.', field: 'name'),
      );
    }
    final reason = BonusReason(
      id: _store.nextId('motivo'),
      clubId: clubId,
      name: name,
      defaultPoints: defaultPoints,
    );
    _store.bonusReasons.add(reason);
    return _ok(reason);
  }

  @override
  Future<Result<BonusReason>> update({
    required String id,
    required String name,
    required int defaultPoints,
  }) {
    final index = _store.bonusReasons.indexWhere((reason) => reason.id == id);
    if (index < 0) return _fail(const NotFound('este motivo'));
    final updated = _store.bonusReasons[index].copyWith(
      name: name,
      defaultPoints: defaultPoints,
    );
    _store.bonusReasons[index] = updated;
    return _ok(updated);
  }

  @override
  Future<Result<void>> archive(String id) {
    final index = _store.bonusReasons.indexWhere((reason) => reason.id == id);
    if (index < 0) return _fail<void>(const NotFound('este motivo'));
    _store.bonusReasons[index] = _store.bonusReasons[index].copyWith(
      archivedAt: DateTime.now(),
    );
    return _ok<void>(null);
  }
}

class DemoBonusEntryRepository implements BonusEntryRepository {
  DemoBonusEntryRepository(this._store);

  final DemoStore _store;

  @override
  Future<Result<List<BonusEntry>>> listByYear(String clubId, LionsYear year) => _ok(_store.bonusEntriesOfYear(year));

  @override
  Future<Result<void>> create(BonusEntryDraft draft) {
    final year = LionsYear.fromDate(draft.date);
    if (_store.statusOf(year).blocksWriting) {
      return _fail<void>(YearClosed(year.label));
    }

    final reason = _store.bonusReasons.where((reason) => reason.id == draft.bonusReasonId).firstOrNull;
    if (reason == null) return _fail<void>(const NotFound('este motivo'));

    // O valor é lido do motivo agora e gravado em cada linha: alterar o padrão
    // depois não reescreve o passado.
    for (final memberId in draft.memberIds) {
      final member = _store.memberById(memberId);
      _store.bonusEntries.add(
        BonusEntry(
          id: _store.nextId('avulso'),
          clubId: draft.clubId,
          bonusReasonId: reason.id,
          reasonName: reason.name,
          memberId: memberId,
          memberName: member?.fullName ?? '',
          date: draft.date,
          points: reason.defaultPoints,
          note: draft.note,
          createdByName: 'Marta Nogueira',
          createdAt: DateTime.now(),
        ),
      );
    }
    return _ok<void>(null);
  }
}

class DemoRankingRepository implements RankingRepository {
  DemoRankingRepository(this._store);

  final DemoStore _store;

  @override
  Future<Result<List<MemberScore>>> scores(String clubId, LionsYear year) => _ok(_store.scoresOf(year));

  @override
  Future<Result<List<MemberScore>>> publicScores(String slug, LionsYear year) {
    if (slug != _store.club.slug || _store.club.isBlocked) {
      return _fail(const NotFound('este clube'));
    }
    return _ok(_store.scoresOf(year));
  }

  @override
  Future<Result<Statement>> statement(String memberId, LionsYear year) {
    final statement = _store.statementOf(memberId, year);
    if (statement == null) return _fail(const NotFound('o associado'));
    return _ok(statement.copyWith(position: _positionOf(memberId, year)));
  }

  @override
  Future<Result<Statement>> publicStatement({
    required String slug,
    required LionsYear year,
    required String memberId,
  }) {
    if (slug != _store.club.slug || _store.club.isBlocked) {
      return _fail(const NotFound('este clube'));
    }
    final position = _positionOf(memberId, year);
    // Extrato público só de quem aparece no ranking do ano. Dirigente e quem
    // saiu respondem 'não encontrado' — a mesma resposta de slug inexistente.
    if (position == null) return _fail(const NotFound('o associado'));

    final statement = _store.statementOf(memberId, year);
    if (statement == null) return _fail(const NotFound('o associado'));
    return _ok(statement.copyWith(position: position));
  }

  @override
  Future<Result<PointsTable>> pointsTable(String clubId) => _ok(_pointsTable());

  @override
  Future<Result<PointsTable>> publicPointsTable(String slug) {
    if (slug != _store.club.slug || _store.club.isBlocked) {
      return _fail(const NotFound('este clube'));
    }
    return _ok(_pointsTable());
  }

  PointsTable _pointsTable() => PointsTable.from(
    activityTypes: [
      for (final type in _store.activityTypes)
        if (type.isOffered) PointsTableRow(name: type.name, points: type.defaultPoints),
    ],
    bonusReasons: [
      for (final reason in _store.bonusReasons)
        if (reason.isOffered) PointsTableRow(name: reason.name, points: reason.defaultPoints),
    ],
  );

  /// Posição no ranking, ou `null` para quem não concorre. A decisão de posição
  /// é do domínio: monta o mesmo [Ranking] que a tela veria.
  int? _positionOf(String memberId, LionsYear year) => Ranking.from(
    year: year,
    scores: _store.scoresOf(year),
    status: _store.statusOf(year),
    // Só a posição interessa aqui, e ela não depende de haver atividade.
    hasActivity: true,
  ).entries.where((entry) => entry.memberId == memberId).firstOrNull?.position;
}

/// O painel do administrador da plataforma, sobre um só clube.
class DemoAdminRepository implements AdminRepository {
  DemoAdminRepository(this._store);

  final DemoStore _store;

  @override
  Future<Result<List<AdminClub>>> listClubs() => _ok([
    AdminClub(
      id: _store.club.id,
      name: _store.club.name,
      state: _store.club.state,
      memberCount: _store.members.length,
      isBlocked: _store.club.isBlocked,
    ),
  ]);

  @override
  Future<Result<AdminClubDetail>> clubDetail(String clubId) => _ok(
    AdminClubDetail(
      club: _store.club,
      accesses: [
        for (final access in _store.accesses)
          AdminAccess(
            role: access.role,
            memberId: access.memberId,
            memberName: access.memberName,
            authUserId: access.authUserId,
            identity: access.identity,
          ),
      ],
      members: [..._store.members.where((member) => member.active)],
      closedYears: [
        for (final entry in _store.yearStatuses.entries)
          if (entry.value.closedAt != null) LionsYear(entry.key),
      ],
      pendingPartnerInvite: _store.partnerInvite,
    ),
  );

  @override
  Future<Result<void>> revokeAccess({
    required String clubId,
    required ClubRole role,
  }) {
    final antes = _store.accesses.length;
    _store.accesses.removeWhere((access) => access.role == role);

    // Mesma recusa do banco: revogar cargo vago não é sucesso silencioso.
    if (_store.accesses.length == antes) {
      return _fail<void>(const NotFound('ninguém ocupando esse cargo'));
    }
    // O mandato do ano **não** é mexido — é a regra que a `0017` documenta.
    return _ok<void>(null);
  }

  @override
  Future<Result<PartnerInvite>> issuePartnerInvite({
    required String clubId,
    required ClubRole role,
  }) {
    _store.partnerInvite = PartnerInvite(
      code: 'LIONS-DEMO02',
      role: role,
      expiresAt: DateTime.now().add(const Duration(days: 7)),
    );
    return _ok(_store.partnerInvite!);
  }

  @override
  Future<Result<List<AdminInvite>>> listFounderInvites() => _ok([..._store.founderInvites]);

  @override
  Future<Result<AdminInvite>> issueFounderInvite({required String note}) {
    final invite = AdminInvite(
      // Sufixo pelo tamanho da lista: na vitrine não há banco para gerar
      // código, e um valor aleatório mudaria a cada recarga.
      code: 'LIONS-NOVO${_store.founderInvites.length}',
      note: note,
      createdAt: DateTime.now(),
      expiresAt: DateTime.now().add(const Duration(days: 30)),
    );
    _store.founderInvites.insert(0, invite);
    return _ok(invite);
  }

  @override
  Future<Result<void>> revokeFounderInvite(String code) {
    final index = _store.founderInvites.indexWhere((invite) => invite.code == code);
    if (index < 0) return _fail<void>(const InvalidInvite());

    _store.founderInvites[index] = _store.founderInvites[index].copyWith(
      revokedAt: DateTime.now(),
    );
    return _ok<void>(null);
  }

  @override
  Future<Result<void>> setBlocked({
    required String clubId,
    required bool blocked,
  }) {
    _store.club = _store.club.copyWith(
      blockedAt: blocked ? DateTime.now() : null,
    );
    return _ok<void>(null);
  }

  @override
  Future<Result<void>> reopenYear({
    required String clubId,
    required LionsYear year,
  }) {
    final status = _store.statusOf(year);
    _store.yearStatuses[year.startYear] = status.copyWith(
      reopenedAt: DateTime.now(),
      closedAt: null,
    );
    return _ok<void>(null);
  }

  @override
  Future<Result<void>> restoreAccess({
    required String clubId,
    required ClubRole role,
    required String memberId,
    required String authUserId,
  }) {
    final member = _store.memberById(memberId);
    if (member == null) return _fail<void>(const NotFound('o associado'));
    _store.accesses.removeWhere((access) => access.role == role);
    _store.accesses.add(
      ClubAccess(
        id: _store.nextId('acesso'),
        clubId: clubId,
        role: role,
        memberId: memberId,
        memberName: member.fullName,
        authUserId: authUserId,
        identity: authUserId,
      ),
    );
    return _ok<void>(null);
  }
}
