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
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/presentation/board_tab.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/member_score.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, Session, User;
import 'package:tekton_core/tekton_core.dart' show AppNavigationBar;

final _now = DateTime(2026, 12, 3);
final _year = LionsYear.fromDate(_now);
const _slug = 'ji-parana';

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

class _FakeAuth implements AuthRepository {
  _FakeAuth({this.isMember = false, this.isPlatformAdmin = false});

  @override
  final bool isMember;

  @override
  final bool isPlatformAdmin;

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
  bool get sawOfficerNotice => true;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used in this test');
}

class _UnusedActivityTypeRepository implements ActivityTypeRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used in this test');
}

ProviderContainer _container(AuthRepository auth) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    authRepositoryProvider.overrideWithValue(auth),
    isSignedInProvider.overrideWithValue(true),
    nowProvider.overrideWithValue(_now),
    currentClubProvider.overrideWith((ref) async => _club),
    myClubAccessProvider(_club.id).overrideWith((ref) async => null),
    clubYearsProvider(_club.id).overrideWith((ref) async => [_year]),
    clubRankingProvider(_club.id, _year).overrideWith((ref) async => _ranking),
    pendingApprovalsProvider.overrideWith((ref) async => const PendingApprovals()),
    activityTypeRepositoryProvider.overrideWithValue(_UnusedActivityTypeRepository()),
    allActivityTypesProvider(_club.id).overrideWith((ref) async => const []),
    publicClubProvider(_slug).overrideWith((ref) async => _club),
    publicClubYearsProvider(_slug).overrideWith((ref) async => [_year]),
    publicRankingProvider(_slug, _year).overrideWith((ref) async => _ranking),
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
  await tester.pumpAndSettle();
  return router;
}

String _path(GoRouter router) => router.routerDelegate.currentConfiguration.uri.path;

int _markedTab(WidgetTester tester) => tester.widget<AppNavigationBar>(find.byKey(BoardShellKeys.bar)).selectedIndex;

/// A concrete address for each declared pattern: `:id` becomes `a1`.
String _concrete(String pattern) => pattern.replaceAll(':id', 'a1');

/// The pages behind these routes read the database in ways this test does not fake; the wrap is what is checked.
void _ignoreDataErrors(WidgetTester tester) {
  while (tester.takeException() != null) {}
}

void main() {
  group('board shell route', () {
    // REQ-105: the bar is on every screen of the club, with the 5 tabs in order
    for (final pattern in Routes.all.where((path) => path == Routes.club || path.startsWith('${Routes.club}/'))) {
      testWidgets('should wrap every club route in the board shell: $pattern', (tester) async {
        final router = await _pumpApp(tester, _container(_FakeAuth()), _concrete(pattern));
        _ignoreDataErrors(tester);

        expect(_path(router), _concrete(pattern));
        expect(find.byKey(BoardShellKeys.bar), findsOneWidget);
        final labels = tester
            .widget<AppNavigationBar>(find.byKey(BoardShellKeys.bar))
            .destinations
            .map((destination) => destination.label)
            .toList();
        expect(labels, ['Aprovações', 'Eventos', 'Associados', 'Ranking', 'Perfil']);
        expect(_markedTab(tester), BoardTab.fromLocation(_concrete(pattern)).index);
      });
    }

    // REQ-105: "presidente em qualquer tela do Clube: 0 menus laterais"
    testWidgets('should show no side menu on the board ranking', (tester) async {
      await _pumpApp(tester, _container(_FakeAuth()), Routes.club);

      expect(find.byType(Drawer), findsNothing);
      expect(find.byTooltip('Menu'), findsNothing);
    });

    // REQ-001: the president signs in with the real router: the last screen is Aprovações pendentes, with the tab
    // marked, and the ranking never shows on the way
    testWidgets('should end on pending approvals after the board signs in', (tester) async {
      final container = _container(_FakeAuth());
      final router = container.read(appRouterProvider);
      final visited = <String>[];
      void record() => visited.add(_path(router));
      router.routerDelegate.addListener(record);
      addTearDown(() => router.routerDelegate.removeListener(record));

      await _pumpApp(tester, container, Routes.home);

      expect(_path(router), Routes.pendingApprovals);
      expect(_markedTab(tester), BoardTab.pendingApprovals.index);
      expect(visited, isNot(contains(Routes.club)));
    });

    // REQ-001: João, a member, signs in: 0 board bars
    testWidgets('should not wrap member screens in the board shell', (tester) async {
      final router = await _pumpApp(tester, _container(_FakeAuth(isMember: true)), Routes.club);
      _ignoreDataErrors(tester);

      expect(_path(router), Routes.memberActivities);
      expect(find.byKey(BoardShellKeys.bar), findsNothing);
      expect(find.byKey(MemberShellKeys.bar), findsOneWidget);
    });

    // The platform admin lands on the admin area, without the board bar
    testWidgets('should not wrap admin screens in the board shell', (tester) async {
      final router = await _pumpApp(tester, _container(_FakeAuth(isPlatformAdmin: true)), Routes.home);
      _ignoreDataErrors(tester);

      expect(_path(router), Routes.admin);
      expect(find.byKey(BoardShellKeys.bar), findsNothing);
    });

    // The public ranking has no bar and no menu
    testWidgets('should not wrap public routes in the board shell', (tester) async {
      await _pumpApp(tester, _container(_FakeAuth()), Routes.toPublicRanking(_slug, _year.label));

      expect(find.byKey(BoardShellKeys.bar), findsNothing);
      expect(find.byKey(RankingKeys.actionsMenu), findsNothing);
    });

    // REQ-105: a tab of the board bar has no back arrow
    for (final tab in [BoardShellKeys.pendingApprovals, BoardShellKeys.activities, BoardShellKeys.members]) {
      testWidgets('should show no back arrow on the tab $tab', (tester) async {
        await _pumpApp(tester, _container(_FakeAuth()), Routes.club);

        await tester.tap(find.byKey(tab));
        await tester.pump(const Duration(seconds: 1));
        await tester.pumpAndSettle();
        _ignoreDataErrors(tester);

        expect(find.byKey(AppScaffoldKeys.backButton), findsNothing);
      });
    }

    // REQ-105: switching tabs keeps one bar, fully visible, and only the content cross-fades
    testWidgets('should keep the bar still while switching tabs', (tester) async {
      await _pumpApp(tester, _container(_FakeAuth()), Routes.club);

      await tester.tap(find.byKey(BoardShellKeys.members));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      _ignoreDataErrors(tester);

      expect(find.byKey(BoardShellKeys.bar), findsOneWidget);
      final fades = tester.widgetList<FadeTransition>(
        find.ancestor(of: find.byKey(BoardShellKeys.bar), matching: find.byType(FadeTransition)),
      );
      expect(fades.every((fade) => fade.opacity.value == 1), isTrue);
      expect(_markedTab(tester), BoardTab.members.index);

      await tester.pumpAndSettle();
      _ignoreDataErrors(tester);
    });

    // REQ-105: the president in Eventos taps back on the phone: the ranking opens, with the Ranking tab marked
    testWidgets('should go back to the ranking from a board tab', (tester) async {
      final router = await _pumpApp(tester, _container(_FakeAuth()), Routes.activities);
      _ignoreDataErrors(tester);

      await tester.binding.handlePopRoute();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(_path(router), Routes.club);
      expect(_markedTab(tester), BoardTab.ranking.index);
    });

    // REQ-105: the president in Aprovações taps Ranking: the ranking of the current year, 1 tab marked, Ranking
    testWidgets('should go to the ranking when tapping Ranking', (tester) async {
      final router = await _pumpApp(tester, _container(_FakeAuth()), Routes.pendingApprovals);

      await tester.tap(find.byKey(BoardShellKeys.ranking));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(_path(router), Routes.club);
      expect(_markedTab(tester), BoardTab.ranking.index);
      expect(find.text('João Silva'), findsOneWidget);
    });

    // REQ-106: the president taps Tipos de evento in Perfil: Perfil marked, and the arrow returns to Perfil
    testWidgets('should keep Perfil marked and return to it from Tipos de evento', (tester) async {
      final router = await _pumpApp(tester, _container(_FakeAuth()), Routes.boardProfile);

      await tester.tap(find.byKey(BoardProfileKeys.activityTypes));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      _ignoreDataErrors(tester);

      // `push` keeps the profile below; the screen on top is Tipos de evento.
      expect(find.byKey(ActivityTypesKeys.page), findsOneWidget);
      expect(_markedTab(tester), BoardTab.profile.index);

      await tester.tap(find.byKey(AppScaffoldKeys.backButton));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(_path(router), Routes.boardProfile);
      expect(find.byKey(ActivityTypesKeys.page), findsNothing);
      expect(find.byKey(BoardProfileKeys.page), findsOneWidget);
    });
  });
}
