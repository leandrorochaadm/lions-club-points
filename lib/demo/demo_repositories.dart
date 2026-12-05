import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/demo/demo_store.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/entities/global_cause.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/activity_poll_repository.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_result_repository.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/reminder_subscription_error.dart';
import 'package:lions_club_points/features/approval_notices/domain/repositories/approval_reminder_subscription_repository.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/attendance_approval_repository.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/domain/repositories/admin_repository.dart';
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
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/repositories/membership_decision_repository.dart';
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

class DemoActivityTypeRepository implements ActivityTypeRepository, ActivityTypeStreakWriter {
  DemoActivityTypeRepository(this._store);

  final DemoStore _store;

  @override
  Future<Result<List<ActivityType>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) => _ok(
    // Pelo mesmo `sortedByName` da produção. O `compareTo` cru que estava aqui
    // ignorava maiúsculas de forma diferente do banco: um tipo escrito 'doação'
    // aparecia depois de todos os que começam com maiúscula, só no demo.
    ActivityType.sortedByName(
      _store.activityTypes.where((type) => !onlyOffered || type.isOffered),
    ),
  );

  @override
  Future<Result<ActivityType>> create({
    required String clubId,
    required String name,
    required int defaultPoints,
    String? description,
  }) {
    if (_store.activityTypes.any(
      (type) => type.name.toLowerCase() == name.toLowerCase(),
    )) {
      return _fail(
        const Duplicate('Já existe um tipo com este nome.', field: 'name'),
      );
    }
    // O teto, contando **apenas os oferecidos** — que é o invariante inteiro. Um
    // demo que contasse a lista toda recusaria criação com vaga sobrando, e a
    // pessoa concluiria que o aplicativo tem esse defeito.
    if (!ActivityType.canOfferMore(_store.activityTypes)) {
      return _fail(const ActivityTypeLimitReached());
    }
    final type = ActivityType(
      id: _store.nextId('tipo'),
      clubId: clubId,
      name: name,
      description: description,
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
    String? description,
  }) {
    final index = _store.activityTypes.indexWhere((type) => type.id == id);
    if (index < 0) return _fail(const NotFound('este tipo'));
    final updated = _store.activityTypes[index].copyWith(
      name: name,
      description: description,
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

  @override
  Future<Result<void>> restore(String id) {
    final index = _store.activityTypes.indexWhere((type) => type.id == id);
    if (index < 0) return _fail<void>(const NotFound('este tipo'));
    // O teto é conferido pelo usecase, como no aplicativo real; aqui só o
    // gatilho do banco teria voz, e o demo não tem banco.
    _store.activityTypes[index] = _store.activityTypes[index].copyWith(archivedAt: null);
    return _ok<void>(null);
  }

  // REQ-082
  @override
  Future<Result<void>> setCountsForStreak({required String id, required bool value}) {
    final index = _store.activityTypes.indexWhere((type) => type.id == id);
    if (index < 0) return _fail<void>(const NotFound('este tipo'));
    _store.activityTypes[index] = _store.activityTypes[index].copyWith(countsForStreak: value);
    return _ok<void>(null);
  }
}

class DemoActivityRepository implements ActivityRepository, ActivityDateRangeWriter {
  DemoActivityRepository(this._store);

  final DemoStore _store;

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) => _ok(_store.activitiesOfYear(year));

  @override
  Future<Result<Activity>> byId(String id) {
    final activity = _store.activityById(id);
    if (activity == null) return _fail(const NotFound('a participação'));
    return _ok(activity);
  }

  @override
  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) => createWithDateRange(
    clubId: clubId,
    activityTypeId: activityTypeId,
    name: name,
    startDate: date,
    endDate: date,
    points: points,
    note: note,
    globalCauseId: globalCauseId,
  );

  // REQ-051
  @override
  Future<Result<Activity>> createWithDateRange({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required int points,
    String? note,
    String? globalCauseId,
  }) {
    final closed = _closedYearOf(startDate);
    if (closed != null) return _fail(closed);

    final type = _store.activityTypes.where((type) => type.id == activityTypeId).firstOrNull;
    if (type == null) return _fail(const NotFound('este tipo de participação'));

    final activity = Activity(
      id: _store.nextId('participacao'),
      clubId: clubId,
      activityTypeId: activityTypeId,
      typeName: type.name,
      name: name,
      startDate: startDate,
      endDate: endDate,
      points: points,
      note: note,
      globalCauseId: globalCauseId,
      globalCauseName: _causeName(globalCauseId),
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
    String? note,
    String? globalCauseId,
  }) => updateWithDateRange(
    id: id,
    activityTypeId: activityTypeId,
    name: name,
    startDate: date,
    endDate: date,
    points: points,
    note: note,
    globalCauseId: globalCauseId,
  );

  // REQ-051
  @override
  Future<Result<Activity>> updateWithDateRange({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required int points,
    String? note,
    String? globalCauseId,
  }) {
    final index = _store.activities.indexWhere((activity) => activity.id == id);
    if (index < 0) return _fail(const NotFound('a participação'));

    final closed = _closedYearOf(startDate);
    if (closed != null) return _fail(closed);

    final type = _store.activityTypes.where((type) => type.id == activityTypeId).firstOrNull;
    if (type == null) return _fail(const NotFound('este tipo de participação'));

    final current = _store.activities[index];
    // Built anew instead of copyWith, so a null note or cause clears the field.
    final updated = Activity(
      id: current.id,
      clubId: current.clubId,
      activityTypeId: activityTypeId,
      typeName: type.name,
      name: name,
      startDate: startDate,
      endDate: endDate,
      points: points,
      note: note,
      globalCauseId: globalCauseId,
      globalCauseName: _causeName(globalCauseId),
      canceledAt: current.canceledAt,
      attendanceCount: current.attendanceCount,
    );
    _store.activities[index] = updated;
    return _ok(updated);
  }

  /// Resolve o nome da causa a partir do id, como o `left join` do Postgres faz.
  /// Sem isto, a lista e o extrato do demo mostrariam a causa em branco depois de
  /// salvar — e o defeito pareceria ser da tela.
  String? _causeName(String? id) =>
      id == null ? null : demoGlobalCauses.where((cause) => cause.id == id).firstOrNull?.name;

  @override
  Future<Result<void>> cancel(String id) {
    final index = _store.activities.indexWhere((activity) => activity.id == id);
    if (index < 0) return _fail<void>(const NotFound('a participação'));

    final activity = _store.activities[index];
    final closed = _closedYearOf(activity.startDate);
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
    if (activity == null) return _fail<void>(const NotFound('a participação'));

    final closed = _closedYearOf(activity.startDate);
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

class DemoActivityPollRepository implements ActivityPollRepository {
  DemoActivityPollRepository(this._store);

  final DemoStore _store;

  // REQ-058: an activity has a single poll
  @override
  Future<Result<ActivityPoll>> create({
    required String clubId,
    required String activityId,
    required DateTime deadline,
  }) {
    if (_store.activityPolls.any((poll) => poll.activityId == activityId)) {
      return _fail(const Duplicate('Este dado já está cadastrado.'));
    }
    final poll = ActivityPoll(
      id: 'poll-${_store.activityPolls.length + 1}',
      activityId: activityId,
      deadline: deadline.toUtc(),
    );
    _store.activityPolls.add(poll);
    return _ok(poll);
  }

  // REQ-059
  @override
  Future<Result<ActivityPoll?>> ofActivity(String activityId) =>
      _ok<ActivityPoll?>(_store.activityPolls.where((poll) => poll.activityId == activityId).firstOrNull);

  // REQ-059
  @override
  Future<Result<ActivityPoll>> restart({required String activityId, required DateTime deadline}) {
    final index = _store.activityPolls.indexWhere((poll) => poll.activityId == activityId);
    if (index < 0) return _fail(const PermissionDenied());
    final restarted = ActivityPoll(
      id: _store.activityPolls[index].id,
      activityId: activityId,
      deadline: deadline.toUtc(),
    );
    _store.activityPolls[index] = restarted;
    return _ok(restarted);
  }
}

class DemoPollResultRepository implements PollResultRepository {
  DemoPollResultRepository(this._store);

  final DemoStore _store;

  // REQ-067: every active member of the club, with the answer the board marked or none
  // REQ-068: the demo keeps no member Access, so no row has a WhatsApp
  @override
  Future<Result<List<PollResultEntry>>> ofActivity(String activityId) => _ok([
    for (final member in _store.members)
      if (member.active)
        PollResultEntry(
          memberId: member.id,
          fullName: member.fullName,
          response: _store.pollResponses[activityId]?[member.id],
        ),
  ]);

  // REQ-069: marking again replaces the answer of the member
  @override
  Future<Result<PollAnswerError?>> mark({
    required String activityId,
    required String memberId,
    required Map<DateTime, PollChoice> choices,
    required int guestCount,
  }) {
    _store.pollResponses.putIfAbsent(activityId, () => {})[memberId] = PollResponse(
      memberId: memberId,
      choices: choices,
      guestCount: guestCount,
    );
    return _ok<PollAnswerError?>(null);
  }
}

class DemoAttendanceApprovalRepository implements AttendanceApprovalRepository {
  DemoAttendanceApprovalRepository(this._store);

  final DemoStore _store;

  // REQ-044
  @override
  Future<Result<List<Attendance>>> ofActivity(String activityId) => _ok([
    for (final item in [..._store.pendingAttendances, ..._store.rejectedAttendances])
      if (item.activity.id == activityId) item.attendance,
  ]);

  // REQ-034
  @override
  Future<Result<List<PendingAttendance>>> pending() => _ok([
    // REQ-054: the pending attendance keeps a copy of the activity; the store has the current one.
    for (final item in _store.pendingAttendances)
      if (!(_store.activityById(item.activity.id) ?? item.activity).isCanceled) item,
  ]);

  // REQ-035
  @override
  Future<Result<AttendanceApprovalError?>> approve(String attendanceId) {
    // REQ-046: a rejected attendance can be approved too
    final found = [
      ..._store.pendingAttendances,
      ..._store.rejectedAttendances,
    ].where((item) => item.attendance.id == attendanceId).toList();
    if (found.isEmpty) return _ok(AttendanceApprovalError.notPending);
    _approve(found);
    return _ok(null);
  }

  // REQ-035
  @override
  Future<Result<void>> approveAllOf(String activityId) {
    _approve(_store.pendingAttendances.where((item) => item.activity.id == activityId).toList());
    return _ok<void>(null);
  }

  // REQ-036: a rejected attendance leaves the pending list and never counts in the ranking.
  @override
  Future<Result<AttendanceApprovalError?>> reject(String attendanceId) {
    final found = _store.pendingAttendances.where((item) => item.attendance.id == attendanceId).toList();
    if (found.isEmpty) return _ok(AttendanceApprovalError.notPending);
    for (final item in found) {
      _store.pendingAttendances.remove(item);
      _store.rejectedAttendances.add(_rejected(item));
    }
    return _ok(null);
  }

  PendingAttendance _rejected(PendingAttendance item) {
    final attendance = item.attendance;
    return PendingAttendance(
      attendance: Attendance(
        id: attendance.id,
        activityId: attendance.activityId,
        memberId: attendance.memberId,
        day: attendance.day,
        status: AttendanceStatus.rejected,
        activityName: attendance.activityName,
        points: attendance.points,
        createdAt: attendance.createdAt,
      ),
      member: item.member,
      activity: item.activity,
    );
  }

  void _approve(List<PendingAttendance> items) {
    for (final item in items) {
      _store.pendingAttendances.remove(item);
      _store.rejectedAttendances.remove(item);
      _store.attendance.putIfAbsent(item.activity.id, () => {}).add(item.member.id);
    }
  }
}

/// The demo has no membership request to decide.
class DemoMembershipDecisionRepository implements MembershipDecisionRepository {
  const DemoMembershipDecisionRepository();

  @override
  Future<Result<List<MembershipRequest>>> pending() => _ok(<MembershipRequest>[]);

  @override
  Future<Result<MembershipDecisionOutcome>> approve(String requestId) => _ok(MembershipDecisionOutcome.decided);

  @override
  Future<Result<MembershipDecisionOutcome>> reject(String requestId) => _ok(MembershipDecisionOutcome.decided);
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

  PointsTable _pointsTable() => PointsTable.from([
    for (final type in _store.activityTypes)
      if (type.isOffered)
        PointsTableRow(
          name: type.name,
          description: type.description,
          points: type.defaultPoints,
        ),
  ]);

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

/// As causas globais do demo — a mesma lista do banco, só leitura.
class DemoGlobalCauseRepository implements GlobalCauseRepository {
  const DemoGlobalCauseRepository();

  @override
  // Passa pelo mesmo `sortedByName` da produção. Sem isto, o demo devolveria a
  // lista na ordem em que ela foi escrita, e uma causa acrescentada no fim
  // apareceria fora de ordem só aqui — o demo existe para mostrar o app real.
  Future<Result<List<GlobalCause>>> list() => _ok(GlobalCause.sortedByName(demoGlobalCauses));
}

/// The demo shows the reminder card without talking to a server or turning anything on.
class DemoApprovalReminderSubscriptionRepository implements ApprovalReminderSubscriptionRepository {
  const DemoApprovalReminderSubscriptionRepository();

  @override
  Future<Result<ReminderSubscriptionError?>> enable() => _ok(ReminderSubscriptionError.unsupported);

  @override
  Future<Result<void>> disable() => _ok<void>(null);

  @override
  Future<Result<bool>> isEnabled() => _ok(false);
}
