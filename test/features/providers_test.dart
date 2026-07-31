import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activities/presentation/providers/attendance_form.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_entry.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_reason.dart';
import 'package:lions_club_points/features/bonus/domain/repositories/bonus_repository.dart';
import 'package:lions_club_points/features/bonus/presentation/providers/bonus_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/domain/repositories/member_repository.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

const _year = LionsYear(2026);
const _slug = 'lions-ji-parana-7k2m';

const _club = Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: _slug,
);

const _scores = [
  MemberScore(
    memberId: 'm1',
    fullName: 'Maria Silva',
    points: 120,
    participations: 12,
  ),
  MemberScore(
    memberId: 'm2',
    fullName: 'Ana Costa',
    points: 120,
    participations: 12,
  ),
];

class _FakeClubRepository implements ClubRepository {
  const _FakeClubRepository({this.status});

  final YearStatus? status;

  @override
  Future<Result<Club>> currentClub() async => const Result.success(_club);

  @override
  Future<Result<Club>> bySlug(String slug) async => const Result.success(_club);

  @override
  Future<Result<List<LionsYear>>> yearsWithActivity(String clubId) async =>
      const Result.success([_year, LionsYear(2025)]);

  @override
  Future<Result<List<LionsYear>>> publicYearsWithActivity(String slug) async =>
      const Result.success([_year]);

  @override
  Future<Result<YearStatus>> yearStatus(String clubId, LionsYear year) async =>
      Result.success(status ?? YearStatus.open(year));

  @override
  Future<Result<YearStatus>> publicYearStatus(
    String slug,
    LionsYear year,
  ) async => Result.success(status ?? YearStatus.open(year));

  @override
  Future<Result<void>> closeYear(String clubId, LionsYear year) async =>
      const Result.success(null);

  @override
  Future<Result<ClubRegistration>> register({
    required ClubDraft draft,
    required String slug,
  }) async => const Result.success(
    ClubRegistration(
      club: _club,
      partnerInvite: PartnerInvite(
        code: 'LIONS-3F8PQR',
        role: ClubRole.secretary,
      ),
    ),
  );

  @override
  Future<Result<InvitePreview>> invitePreview(String code) async =>
      const Result.success(
        InvitePreview(status: InviteStatus.valid, kind: InviteKind.founder),
      );

  @override
  Future<Result<void>> acceptInvite(InviteSignUp draft) async =>
      const Result.success(null);
}

class _FakeRankingRepository implements RankingRepository {
  @override
  Future<Result<List<MemberScore>>> scores(
    String clubId,
    LionsYear year,
  ) async => const Result.success(_scores);

  @override
  Future<Result<List<MemberScore>>> publicScores(
    String slug,
    LionsYear year,
  ) async => const Result.success(_scores);

  @override
  Future<Result<Statement>> statement(String memberId, LionsYear year) async =>
      Result.success(
        Statement(
          memberId: memberId,
          memberName: 'Maria Silva',
          year: year,
          entries: [
            StatementEntry(
              date: DateTime(2026, 8, 5),
              kind: ParticipationKind.attendance,
              label: 'Reunião ordinária',
              points: 10,
            ),
          ],
        ),
      );

  @override
  Future<Result<Statement>> publicStatement({
    required String slug,
    required LionsYear year,
    required String memberId,
  }) async => statement(memberId, year);

  @override
  Future<Result<PointsTable>> pointsTable(String clubId) async =>
      Result.success(
        PointsTable.from(
          activityTypes: const [PointsTableRow(name: 'Campanha', points: 15)],
          bonusReasons: const [],
        ),
      );

  @override
  Future<Result<PointsTable>> publicPointsTable(String slug) async =>
      pointsTable('c1');
}

class _FakeMemberRepository implements MemberRepository {
  @override
  Future<Result<List<Member>>> list(String clubId) async =>
      const Result.success([
        Member(id: 'm1', clubId: 'c1', firstName: 'Maria', lastName: 'Silva'),
        Member(
          id: 'm3',
          clubId: 'c1',
          firstName: 'Pedro',
          lastName: 'Lima',
          active: false,
        ),
      ]);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

class _FakeActivityTypeRepository implements ActivityTypeRepository {
  @override
  Future<Result<List<ActivityType>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) async => Result.success([
    const ActivityType(
      id: 't1',
      clubId: 'c1',
      name: 'Reunião ordinária',
      defaultPoints: 10,
    ),
    if (!onlyOffered)
      ActivityType(
        id: 't2',
        clubId: 'c1',
        name: 'Tipo antigo',
        defaultPoints: 5,
        archivedAt: DateTime(2026, 8),
      ),
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

class _FakeActivityRepository implements ActivityRepository {
  _FakeActivityRepository({this.failure});

  final Failure? failure;
  Set<String>? saved;

  Activity get _activity => Activity(
    id: 'a1',
    clubId: 'c1',
    activityTypeId: 't1',
    typeName: 'Reunião ordinária',
    name: 'Reunião',
    date: DateTime(2026, 9, 10),
    points: 10,
  );

  @override
  Future<Result<List<Activity>>> listByYear(
    String clubId,
    LionsYear year,
  ) async => Result.success([_activity]);

  @override
  Future<Result<Activity>> byId(String id) async => Result.success(_activity);

  @override
  Future<Result<Set<String>>> attendanceOf(String activityId) async =>
      const Result.success({'m1'});

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async {
    saved = presentMemberIds;
    if (failure != null) return Result<void>.failure(failure!);
    return const Result.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

class _FakeBonusReasonRepository implements BonusReasonRepository {
  @override
  Future<Result<List<BonusReason>>> list(
    String clubId, {
    bool onlyOffered = true,
  }) async => const Result.success([
    BonusReason(id: 'r1', clubId: 'c1', name: 'Doação', defaultPoints: 10),
  ]);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

class _FakeBonusEntryRepository implements BonusEntryRepository {
  @override
  Future<Result<List<BonusEntry>>> listByYear(
    String clubId,
    LionsYear year,
  ) async => Result.success([
    BonusEntry(
      id: 'b1',
      clubId: 'c1',
      bonusReasonId: 'r1',
      reasonName: 'Doação',
      memberId: 'm1',
      memberName: 'Maria Silva',
      date: DateTime(2026, 9, 3),
      points: 10,
      note: 'doou cestas',
    ),
  ]);

  @override
  Future<Result<void>> create(BonusEntryDraft draft) async =>
      const Result.success(null);
}

class _FakeClubAccessRepository implements ClubAccessRepository {
  @override
  Future<Result<List<ClubAccess>>> list(String clubId) async =>
      const Result.success([
        ClubAccess(
          id: 'ac1',
          clubId: 'c1',
          role: ClubRole.president,
          memberId: 'm1',
          memberName: 'Maria Silva',
          authUserId: 'u1',
        ),
      ]);

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} não é usado no teste');
}

ProviderContainer _container({
  YearStatus? status,
  _FakeActivityRepository? activities,
}) => ProviderContainer(
  overrides: [
    nowProvider.overrideWithValue(DateTime(2026, 9, 10)),
    clubRepositoryProvider.overrideWithValue(
      _FakeClubRepository(status: status),
    ),
    clubAccessRepositoryProvider.overrideWithValue(_FakeClubAccessRepository()),
    rankingRepositoryProvider.overrideWithValue(_FakeRankingRepository()),
    memberRepositoryProvider.overrideWithValue(_FakeMemberRepository()),
    activityTypeRepositoryProvider.overrideWithValue(
      _FakeActivityTypeRepository(),
    ),
    activityRepositoryProvider.overrideWithValue(
      activities ?? _FakeActivityRepository(),
    ),
    bonusReasonRepositoryProvider.overrideWithValue(
      _FakeBonusReasonRepository(),
    ),
    bonusEntryRepositoryProvider.overrideWithValue(_FakeBonusEntryRepository()),
  ],
);

void main() {
  group('clube', () {
    test('o ano em andamento é derivado da data de hoje', () {
      final container = _container();
      addTearDown(container.dispose);

      expect(container.read(currentLionsYearProvider).label, '2026-2027');
    });

    test('o clube da sessão e o clube público chegam prontos', () async {
      final container = _container();
      addTearDown(container.dispose);

      expect(
        (await container.read(currentClubProvider.future)).name,
        'Lions Clube de Ji-Paraná',
      );
      expect(
        (await container.read(publicClubProvider(_slug).future)).slug,
        _slug,
      );
    });

    test('o filtro oferece só os anos com atividade', () async {
      final container = _container();
      addTearDown(container.dispose);

      final years = await container.read(clubYearsProvider('c1').future);
      expect(years.map((year) => year.label), ['2026-2027', '2025-2026']);

      final publicYears = await container.read(
        publicClubYearsProvider(_slug).future,
      );
      expect(publicYears.single.label, '2026-2027');
    });

    test('o estado do ano chega para as duas famílias de rota', () async {
      final container = _container();
      addTearDown(container.dispose);

      expect(
        (await container.read(yearStatusProvider('c1', _year).future)).isClosed,
        isFalse,
      );
      expect(
        (await container.read(
          publicYearStatusProvider(_slug, _year).future,
        )).isClosed,
        isFalse,
      );
    });

    test('a lista de acessos chega', () async {
      final container = _container();
      addTearDown(container.dispose);

      final accesses = await container.read(clubAccessesProvider('c1').future);
      expect(accesses.single.memberName, 'Maria Silva');
    });
  });

  group('ranking', () {
    test(
      'o provider junta pontuação e estado do ano, e o domínio posiciona',
      () async {
        final container = _container();
        addTearDown(container.dispose);

        final ranking = await container.read(
          clubRankingProvider('c1', _year).future,
        );

        // Empate em pontos e participações: os dois em 1º.
        expect(ranking.entries.map((entry) => entry.position), [1, 1]);
        expect(ranking.status.isClosed, isFalse);
      },
    );

    test('o ranking público segue a mesma regra', () async {
      final container = _container();
      addTearDown(container.dispose);

      final ranking = await container.read(
        publicRankingProvider(_slug, _year).future,
      );

      expect(ranking.entries.length, 2);
      expect(ranking.leaders.length, 2);
    });

    test('o ano encerrado chega junto do ranking', () async {
      final container = _container(
        status: YearStatus(year: _year, closedAt: DateTime(2027, 6, 30)),
      );
      addTearDown(container.dispose);

      final ranking = await container.read(
        clubRankingProvider('c1', _year).future,
      );

      expect(ranking.status.isClosed, isTrue);
    });

    test('extrato e tabela de pontos chegam prontos', () async {
      final container = _container();
      addTearDown(container.dispose);

      final statement = await container.read(
        memberStatementProvider('m1', _year).future,
      );
      expect(statement.total, 10);

      final publicStatement = await container.read(
        publicMemberStatementProvider(_slug, _year, 'm1').future,
      );
      expect(publicStatement.memberName, 'Maria Silva');

      final table = await container.read(clubPointsTableProvider('c1').future);
      expect(table.activityTypes.single.name, 'Campanha');

      final publicTable = await container.read(
        publicPointsTableProvider(_slug).future,
      );
      expect(publicTable.isEmpty, isFalse);
    });

    test('o texto compartilhado é montado pelo domínio', () async {
      final container = _container();
      addTearDown(container.dispose);

      final ranking = await container.read(
        clubRankingProvider('c1', _year).future,
      );
      final text = container.read(buildShareTextProvider)(
        ranking: ranking,
        clubName: 'Lions Clube de Ji-Paraná',
        link: 'https://exemplo/c/$_slug',
        updatedAt: DateTime(2026, 9, 10),
      );

      expect(text, contains('Pontos dos associados — ano 2026-2027'));
    });
  });

  group('associados', () {
    test('a lista completa inclui quem saiu', () async {
      final container = _container();
      addTearDown(container.dispose);

      final members = await container.read(clubMembersProvider('c1').future);
      expect(members.length, 2);
    });

    test('a lista de quem concorre deixa de fora quem saiu', () async {
      // É a lista usada para marcar presença e lançar pontos avulsos.
      final container = _container();
      addTearDown(container.dispose);

      final active = await container.read(activeMembersProvider('c1').future);
      expect(active.single.fullName, 'Maria Silva');
    });

    test('a leitura da lista colada vem do domínio', () {
      final container = _container();
      addTearDown(container.dispose);

      final parsed = container.read(parseMemberListProvider)('Ana Costa\nX');
      expect(parsed.recognized, 1);
      expect(parsed.rejected, ['X']);
    });
  });

  group('atividades', () {
    test(
      'os tipos oferecidos e todos os tipos são listas diferentes',
      () async {
        final container = _container();
        addTearDown(container.dispose);

        final offered = await container.read(
          offeredActivityTypesProvider('c1').future,
        );
        final all = await container.read(allActivityTypesProvider('c1').future);

        expect(offered.length, 1);
        expect(all.length, 2);
        expect(all.last.isOffered, isFalse);
      },
    );

    test('a atividade e a presença já lançada chegam', () async {
      final container = _container();
      addTearDown(container.dispose);

      expect(
        (await container.read(activityByIdProvider('a1').future)).typeName,
        'Reunião ordinária',
      );
      expect(await container.read(activityAttendanceProvider('a1').future), {
        'm1',
      });
      expect(
        (await container.read(
          clubActivitiesProvider('c1', _year).future,
        )).length,
        1,
      );
    });

    test('o envio da presença guarda a seleção inteira', () async {
      final activities = _FakeActivityRepository();
      final container = _container(activities: activities);
      addTearDown(container.dispose);

      await container.read(attendanceFormProvider('a1', 'c1').notifier).save({
        'm1',
        'm2',
      });

      expect(activities.saved, {'m1', 'm2'});
      expect(
        container.read(attendanceFormProvider('a1', 'c1')).hasError,
        isFalse,
      );
    });

    test('a falha do envio chega ao notifier como Failure tipada', () async {
      final activities = _FakeActivityRepository(
        failure: const NetworkFailure(),
      );
      final container = _container(activities: activities);
      addTearDown(container.dispose);

      await container.read(attendanceFormProvider('a1', 'c1').notifier).save({
        'm1',
      });

      final state = container.read(attendanceFormProvider('a1', 'c1'));
      expect(state.hasError, isTrue);
      expect(state.error, isA<NetworkFailure>());
    });
  });

  group('pontos avulsos', () {
    test('motivos e lançamentos do ano chegam', () async {
      final container = _container();
      addTearDown(container.dispose);

      expect(
        (await container.read(
          offeredBonusReasonsProvider('c1').future,
        )).single.name,
        'Doação',
      );
      expect(
        (await container.read(allBonusReasonsProvider('c1').future)).length,
        1,
      );
      expect(
        (await container.read(
          clubBonusEntriesProvider('c1', _year).future,
        )).single.note,
        'doou cestas',
      );
    });

    test('o caso de uso de lançamento vem montado do grafo', () async {
      final container = _container();
      addTearDown(container.dispose);

      final result = await container.read(createBonusEntriesProvider)(
        BonusEntryDraft(
          clubId: 'c1',
          bonusReasonId: 'r1',
          date: DateTime(2026, 9, 3),
          note: 'doou cestas',
          memberIds: const ['m1'],
        ),
      );

      expect(result.isSuccess, isTrue);
    });
  });

  group('casos de uso montados pelo grafo', () {
    test('encerrar o ano e cadastrar clube estão ligados', () async {
      final container = _container();
      addTearDown(container.dispose);

      expect(
        (await container.read(closeYearProvider)('c1', _year)).isSuccess,
        isTrue,
      );
      expect(container.read(slugGeneratorProvider), isA<Object>());
      expect(container.read(cancelActivityProvider), isA<Object>());
      expect(container.read(startQuickMeetingProvider), isA<Object>());
    });
  });
}
