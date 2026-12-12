import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_response_providers.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/gamification/presentation/providers/meeting_streak_providers.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/ranking_list.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, Session, User;
import 'package:tekton_core/tekton_core.dart' show AppNavigationBar;

import '../../helpers/meeting_streak_fakes.dart';
import '../../helpers/pump_ambient.dart';
import '../../helpers/member_access_fakes.dart';
import '../../helpers/member_activity_fakes.dart';
import '../../helpers/member_attendance_fakes.dart';
import '../../helpers/poll_response_fakes.dart';

final _now = DateTime(2026, 12, 3);
final _year = LionsYear.fromDate(_now);
const _slug = 'ji-parana';

final _access = MemberAccess(
  id: 'ma1',
  clubId: 'c1',
  memberId: 'm1',
  whatsApp: '69999990001',
  createdAt: _now,
  clubName: 'Lions Clube de Ji-Paraná',
  clubSlug: _slug,
  memberName: 'João Silva',
);

const _club = Club(
  id: 'c1',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Pedro Lima',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: _slug,
);

final _ranking = Ranking.from(
  year: _year,
  scores: const [MemberScore(memberId: 'm1', fullName: 'João Silva', points: 120, participations: 12)],
  status: YearStatus.open(_year),
  hasActivity: true,
);

final _statement = Statement(
  memberId: 'm1',
  memberName: 'João Silva',
  year: _year,
  entries: [StatementEntry(date: DateTime(2026, 8, 5), label: 'Reunião', points: 120)],
);

class _FakeAuth implements AuthRepository {
  _FakeAuth({required this.isMember});

  @override
  final bool isMember;

  @override
  Session? get currentSession => Session(
    accessToken: 'token',
    tokenType: 'bearer',
    user: const User(
      id: '00000000-0000-0000-0000-000000000001',
      appMetadata: {},
      userMetadata: {},
      aud: 'authenticated',
      createdAt: '2026-12-03T00:00:00Z',
    ),
  );

  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  bool get mustChangePassword => false;

  @override
  bool get isPlatformAdmin => false;

  @override
  bool get sawOfficerNotice => true;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used in this test');
}

final _lastYear = LionsYear(_year.startYear - 1);

/// João signed in as a member, with the dinner of 20/12 and its poll, and the ranking of this year and the last.
ProviderContainer _memberContainer() => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    authRepositoryProvider.overrideWithValue(_FakeAuth(isMember: true)),
    isSignedInProvider.overrideWithValue(true),
    nowProvider.overrideWithValue(_now),
    myMemberAccessProvider.overrideWith((ref) async => _access),
    publicMemberStatementProvider(_slug, _year, 'm1').overrideWith((ref) async => _statement),
    publicMemberStatementProvider(_slug, _lastYear, 'm1').overrideWith((ref) async => _statement),
    publicClubProvider(_slug).overrideWith((ref) async => _club),
    publicClubYearsProvider(_slug).overrideWith((ref) async => [_year, _lastYear]),
    publicRankingProvider(_slug, _year).overrideWith((ref) async => _ranking),
    publicRankingProvider(_slug, _lastYear).overrideWith((ref) async => _ranking),
    publicPointsTableProvider(_slug).overrideWith(
      (ref) async => PointsTable.from(const [PointsTableRow(name: 'Reunião ordinária', points: 10)]),
    ),
    meetingStreakRepositoryProvider.overrideWithValue(FakeMeetingStreakRepository()),
    memberTodayProvider.overrideWith((ref) async => _now),
    memberActivityRepositoryProvider.overrideWithValue(
      FakeMemberActivityRepository()..activities = [MemberActivity(activity: dinnerActivity(), poll: dinnerPoll)],
    ),
    memberAttendanceRepositoryProvider.overrideWithValue(FakeMemberAttendanceRepository()),
    pollResponseRepositoryProvider.overrideWithValue(FakePollResponseRepository()),
    memberAccessRepositoryProvider.overrideWithValue(FakeMemberAccessRepository()),
  ],
);

/// The president: same kind of session, never a member account.
ProviderContainer _presidentContainer() => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    authRepositoryProvider.overrideWithValue(_FakeAuth(isMember: false)),
    isSignedInProvider.overrideWithValue(true),
    nowProvider.overrideWithValue(_now),
    currentClubProvider.overrideWith((ref) async => _club),
    myClubAccessProvider(_club.id).overrideWith((ref) async => null),
    clubYearsProvider(_club.id).overrideWith((ref) async => [_year]),
    clubRankingProvider(_club.id, _year).overrideWith((ref) async => _ranking),
  ],
);

Future<GoRouter> _pumpApp(WidgetTester tester, ProviderContainer container, String location) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(container.dispose);
  final router = container.read(appRouterProvider);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: LionsTheme.light,
        routerConfig: router,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    ),
  );
  router.go(location);
  await tester.pump(const Duration(seconds: 1));
  // The home has an endless background animation.
  await pumpAmbient(tester);
  return router;
}

String _path(GoRouter router) => router.routerDelegate.currentConfiguration.uri.path;

Future<void> _tapTab(WidgetTester tester, Key tab) async {
  await tester.tap(find.byKey(tab));
  await tester.pump(const Duration(seconds: 1));
  // The home has an endless background animation.
  await pumpAmbient(tester);
}

int _markedTab(WidgetTester tester) => tester.widget<AppNavigationBar>(find.byKey(MemberShellKeys.bar)).selectedIndex;

void main() {
  group('member shell route', () {
    // REQ-088 C1: João is on Presença and taps Ranking: sees the club ranking of the current year, with 1 You card
    testWidgets('should open the club ranking of the current year with the You card when tapping Ranking', (
      tester,
    ) async {
      final router = await _pumpApp(tester, _memberContainer(), '/associado/eventos');

      await _tapTab(tester, MemberShellKeys.ranking);

      expect(_path(router), '/associado/ranking');
      expect(find.byKey(MemberRankingKeys.page), findsOneWidget);
      expect(find.textContaining('2026-2027'), findsWidgets);
      expect(find.byKey(GamificationKeys.youCard), findsOneWidget);
      expect(_markedTab(tester), 0);
    });

    // REQ-088 C3: João, with 120 points in the year, taps Extrato: sees his statement with 120 points
    testWidgets('should show the statement with 120 points when tapping Extrato', (tester) async {
      final router = await _pumpApp(tester, _memberContainer(), '/associado/eventos');

      await _tapTab(tester, MemberShellKeys.statement);

      expect(_path(router), '/associado');
      expect(
        find.descendant(of: find.byKey(RankingKeys.statementTotal), matching: find.textContaining('120')),
        findsOneWidget,
      );
      expect(_markedTab(tester), 2);
    });

    // REQ-088 C4: João opens the poll answer of the 20/12 dinner: the bar stays at the bottom, with 4 tabs
    testWidgets('should keep the bar with 4 tabs on the poll answer page', (tester) async {
      await _pumpApp(tester, _memberContainer(), '/associado/eventos/a1/enquete');

      expect(find.byKey(ActivityPollAnswerKeys.page), findsOneWidget);
      expect(find.byKey(MemberShellKeys.bar), findsOneWidget);
      expect(tester.widget<AppNavigationBar>(find.byKey(MemberShellKeys.bar)).destinations, hasLength(4));
      expect(_markedTab(tester), 1);
    });

    // REQ-088 C5: the president signs in: 0 member bars, with the board bar (REQ-105)
    testWidgets('should show no member bar to the president on /clube', (tester) async {
      final router = await _pumpApp(tester, _presidentContainer(), Routes.club);

      expect(_path(router), '/clube');
      expect(find.byKey(MemberShellKeys.bar), findsNothing);
      expect(find.byKey(BoardShellKeys.bar), findsOneWidget);
    });

    // REQ-088: a statement opened from the Ranking tab keeps the bar, with Ranking marked and a back arrow
    testWidgets('should keep the bar when opening a statement from the ranking', (tester) async {
      final router = await _pumpApp(tester, _memberContainer(), '/associado/ranking');

      await tester.tap(find.descendant(of: find.byType(RankingList), matching: find.text('João Silva')));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(_path(router), '/associado/ranking/m1');
      expect(find.byKey(RankingKeys.statementTotal), findsOneWidget);
      expect(find.byKey(MemberShellKeys.bar), findsOneWidget);
      expect(_markedTab(tester), 0);
      expect(find.byKey(AppScaffoldKeys.backButton), findsOneWidget);
    });

    // REQ-088: the points table opened from the Ranking tab keeps the bar, with Ranking marked and a back arrow
    testWidgets('should keep the bar when opening the points table from the ranking', (tester) async {
      final router = await _pumpApp(tester, _memberContainer(), '/associado/ranking');

      await tester.tap(find.byKey(RankingKeys.pointsTableButton));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(_path(router), '/associado/ranking/tabela-de-pontos');
      expect(find.text('Reunião ordinária'), findsOneWidget);
      expect(find.byKey(MemberShellKeys.bar), findsOneWidget);
      expect(_markedTab(tester), 0);
      expect(find.byKey(AppScaffoldKeys.backButton), findsOneWidget);
    });

    // REQ-088: choosing another year stays on the Ranking tab, and the statement opens in that year
    testWidgets('should keep the bar and the chosen year when switching the ranking year', (tester) async {
      final router = await _pumpApp(tester, _memberContainer(), '/associado/ranking');

      await tester.tap(find.byKey(RankingKeys.yearSelector));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_lastYear.label).last);
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.toString(), '/associado/ranking?ano=${_lastYear.label}');
      expect(find.textContaining(_lastYear.label), findsWidgets);
      expect(find.byKey(MemberShellKeys.bar), findsOneWidget);
      expect(_markedTab(tester), 0);

      await tester.tap(find.descendant(of: find.byType(RankingList), matching: find.text('João Silva')));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.toString(), '/associado/ranking/m1?ano=${_lastYear.label}');
      expect(find.byKey(RankingKeys.statementTotal), findsOneWidget);
      expect(find.byKey(MemberShellKeys.bar), findsOneWidget);
    });

    // REQ-088: the ranking tab is a root address, without back arrow
    testWidgets('should declare the ranking tab as a root without back arrow', (tester) async {
      expect(Routes.memberRanking, '/associado/ranking');
      expect(Routes.all, contains(Routes.memberRanking));
      expect(Routes.parentOf('/associado/ranking'), isNull);

      await _pumpApp(tester, _memberContainer(), '/associado/ranking');

      expect(find.byKey(MemberRankingKeys.page), findsOneWidget);
      expect(find.byType(BackButton), findsNothing);
      // The member is signed in: the public ranking of the tab has no sign in button.
      expect(find.byKey(RankingKeys.signInButton), findsNothing);
    });

    // REQ-088: inside the bar, the statement drops the home icons the bar replaces
    testWidgets('should hide the home icons the bar replaces', (tester) async {
      await _pumpApp(tester, _memberContainer(), '/associado');

      expect(find.byKey(MemberShellKeys.bar), findsOneWidget);
      expect(find.byKey(MemberHomeKeys.ranking), findsNothing);
      expect(find.byKey(MemberHomeKeys.activities), findsNothing);
      expect(find.byKey(MemberHomeKeys.myAttendances), findsNothing);
      expect(find.byKey(MemberHomeKeys.myAccess), findsNothing);
      expect(find.byKey(SignOutKeys.button), findsNothing);
    });

    // REQ-089 C1: João, app on version 1.2.0, build 45, last change 81232bc, taps Perfil: sees
    // "Versão 1.2.0 (45) · 81232bc", 1 "Meu acesso" item and 1 "Sair" button
    testWidgets('should open the profile when tapping Perfil', (tester) async {
      final router = await _pumpApp(tester, _memberContainer(), '/associado');

      await _tapTab(tester, MemberShellKeys.profile);

      expect(_path(router), '/associado/perfil');
      expect(find.byKey(MemberProfileKeys.page), findsOneWidget);
      expect(find.byKey(MemberProfileKeys.myAccess), findsOneWidget);
      expect(find.byKey(MemberProfileKeys.signOut), findsOneWidget);
      expect(_markedTab(tester), 3);
      expect(find.byType(BackButton), findsNothing);
      expect(find.byKey(AppScaffoldKeys.backButton), findsNothing);
    });
  });
}
