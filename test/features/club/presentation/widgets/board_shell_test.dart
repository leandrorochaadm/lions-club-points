import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/presentation/board_tab.dart';
import 'package:lions_club_points/features/club/presentation/widgets/board_shell.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_attendance_group.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppNavDestination, AppNavigationBar;

import '../../../../helpers/pending_attendance_fixtures.dart';
import '../../../../helpers/screen_guard.dart';

/// [attendances] pending attendances of the meeting and [requests] membership requests.
PendingApprovals _pending({required int attendances, required int requests}) => PendingApprovals(
  attendanceGroups: [
    if (attendances > 0)
      PendingAttendanceGroup(activity: meeting, attendances: pendingAttendancesOf(meeting, attendances)),
  ],
  membershipRequests: [for (var i = 0; i < requests; i++) requestCreatedAt('r-$i', DateTime(2026, 12, 1 + i))],
);

/// Every board tab with a [BoardShell] around a page that shows its path, as the router builds it.
Future<GoRouter> _pumpShell(
  WidgetTester tester, {
  Future<PendingApprovals> Function()? pending,
  String location = '/clube/aprovacoes',
  double width = 360,
  bool reduceMotion = false,
}) async {
  tester.view.physicalSize = Size(width, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      pendingApprovalsProvider.overrideWith((ref) => (pending ?? () async => const PendingApprovals())()),
    ],
  );
  addTearDown(container.dispose);

  Page<void> page(GoRouterState state) => NoTransitionPage(
    child: BoardShell(
      location: state.uri.path,
      child: Scaffold(body: Text('tela: ${state.uri.path}')),
    ),
  );

  final router = GoRouter(
    initialLocation: location,
    routes: [
      for (final path in [for (final tab in BoardTab.values) tab.location])
        GoRoute(path: path, pageBuilder: (context, state) => page(state)),
      GoRoute(path: Routes.toMemberStatement('m1'), pageBuilder: (context, state) => page(state)),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MediaQuery(
        data: MediaQueryData(size: Size(width, 780), disableAnimations: reduceMotion),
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
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

int _markedTab(WidgetTester tester) => tester.widget<AppNavigationBar>(find.byKey(BoardShellKeys.bar)).selectedIndex;

List<String> _recordHaptics(WidgetTester tester) {
  final haptics = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate') haptics.add('${call.arguments}');
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return haptics;
}

Finder _badgeText(String text) =>
    find.descendant(of: find.byKey(BoardShellKeys.pendingApprovals), matching: find.text(text));

AppNavDestination _destination(WidgetTester tester, BoardTab tab) =>
    tester.widget<AppNavigationBar>(find.byKey(BoardShellKeys.bar)).destinations[tab.index];

void main() {
  group('BoardShell', () {
    // REQ-105: 5 tabs, in this order, with the labels always visible
    testWidgets('should show the five tabs in order', (tester) async {
      await _pumpShell(tester);

      final bar = tester.widget<AppNavigationBar>(find.byKey(BoardShellKeys.bar));
      expect(bar.destinations.map((destination) => destination.label), [
        'Aprovações',
        'Eventos',
        'Associados',
        'Ranking',
        'Perfil',
      ]);
      expect(_markedTab(tester), BoardTab.pendingApprovals.index);
    });

    // REQ-105: the president in Aprovações taps Ranking: 1 tab marked, Ranking
    testWidgets('should go to the ranking when tapping Ranking', (tester) async {
      final router = await _pumpShell(tester);
      final haptics = _recordHaptics(tester);

      await tester.tap(find.byKey(BoardShellKeys.ranking));
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, Routes.club);
      expect(find.text('tela: ${Routes.club}'), findsOneWidget);
      expect(_markedTab(tester), BoardTab.ranking.index);
      expect(haptics, ['HapticFeedbackType.selectionClick']);
    });

    // Tapping the marked tab keeps the same screen, without stacking and without vibrating
    testWidgets('should not stack or vibrate when tapping the marked tab', (tester) async {
      final router = await _pumpShell(tester);
      final haptics = _recordHaptics(tester);

      await tester.tap(find.byKey(BoardShellKeys.pendingApprovals));
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, Routes.pendingApprovals);
      expect(router.canPop(), isFalse);
      expect(haptics, isEmpty);
    });

    // REQ-105: the screens opened from a tab keep it marked
    testWidgets('should keep Associados marked on the member statement', (tester) async {
      await _pumpShell(tester, location: Routes.toMemberStatement('m1'));

      expect(_markedTab(tester), BoardTab.members.index);
    });

    // A 360 px screen at 100% text: the 5 labels whole, without overflow
    testWidgets('should show all five labels without overflow at 360 px', (tester) async {
      await _pumpShell(tester);

      for (final label in ['Aprovações', 'Eventos', 'Associados', 'Ranking', 'Perfil']) {
        expect(find.text(label), findsOneWidget, reason: label);
      }
      expect(tester.takeException(), isNull);
    });

    // REQ-105: 25 pending attendances and 2 membership requests: 1 badge "27" on Aprovações
    testWidgets('should show the pending total badge', (tester) async {
      await _pumpShell(tester, pending: () async => _pending(attendances: 25, requests: 2));

      for (final tab in BoardTab.values) {
        expect(_destination(tester, tab).badgeCount, tab == BoardTab.pendingApprovals ? 27 : 0, reason: tab.name);
      }
      expect(_badgeText('27'), findsOneWidget);
    });

    // REQ-105: 1 pending attendance and 0 requests: 1 badge "1"
    testWidgets('should show badge 1 with one pending', (tester) async {
      await _pumpShell(tester, pending: () async => _pending(attendances: 1, requests: 0));

      expect(_badgeText('1'), findsOneWidget);
    });

    // REQ-105: 0 pending: 0 badges
    testWidgets('should hide the badge with nothing pending', (tester) async {
      await _pumpShell(tester, pending: () async => _pending(attendances: 0, requests: 0));

      expect(_destination(tester, BoardTab.pendingApprovals).badgeCount, 0);
      expect(_badgeText('0'), findsNothing);
    });

    // While loading or on failure: no badge, as the count card
    testWidgets('should hide the badge while loading and on failure', (tester) async {
      await _pumpShell(tester, pending: () => Completer<PendingApprovals>().future);
      expect(_destination(tester, BoardTab.pendingApprovals).badgeCount, 0);
      expect(_badgeText('0'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await _pumpShell(tester, pending: () async => throw Exception('offline'));
      expect(_destination(tester, BoardTab.pendingApprovals).badgeCount, 0);
      expect(_badgeText('0'), findsNothing);
    });

    // Reduce motion: the number of the badge changes in place
    testWidgets('should show the badge at once when reduce motion is on', (tester) async {
      final pending = Completer<PendingApprovals>();
      await _pumpShell(tester, pending: () => pending.future, reduceMotion: true);

      pending.complete(_pending(attendances: 25, requests: 2));
      await tester.pump();
      await tester.pump();

      expect(_badgeText('27'), findsOneWidget);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('should pass the screen guards', (tester) async {
      await expectScreenGuards(
        tester,
        build: () => const BoardShell(location: '/clube/aprovacoes', child: Text('content')),
        container: () => ProviderContainer(
          overrides: [
            pendingApprovalsProvider.overrideWith((ref) async => _pending(attendances: 25, requests: 2)),
          ],
        ),
      );
    });
  });
}
