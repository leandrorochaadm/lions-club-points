import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/version_label.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/club/presentation/board_tab.dart';
import 'package:lions_club_points/features/club/presentation/pages/board_profile_page.dart';
import 'package:lions_club_points/features/club/presentation/widgets/board_shell.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppNavigationBar;

const _signInScreen = 'destino: /';

/// Counts the sign outs, and can hold one open; nothing else of the session is used by the page.
class _FakeAuth implements AuthRepository {
  int signOuts = 0;
  Completer<Result<void>>? held;

  @override
  Future<Result<void>> signOut() {
    signOuts++;
    return held?.future ?? Future.value(const Result<void>.success(null));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used in this test');
}

/// The profile inside the board bar, as the app router builds it; each item opens a marker page in the bar.
Future<GoRouter> _pumpPage(WidgetTester tester, _FakeAuth auth, {bool reduceMotion = false}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      pendingApprovalsProvider.overrideWith((ref) async => const PendingApprovals()),
    ],
  );
  addTearDown(container.dispose);

  final router = GoRouter(
    initialLocation: Routes.boardProfile,
    routes: [
      GoRoute(
        path: Routes.home,
        builder: (context, state) => Scaffold(body: Text('destino: ${state.uri.path}')),
      ),
      GoRoute(
        path: Routes.boardProfile,
        builder: (context, state) => BoardShell(location: state.uri.path, child: const BoardProfilePage()),
      ),
      for (final path in [Routes.activityTypes, Routes.accesses, Routes.closeYear])
        GoRoute(
          path: path,
          builder: (context, state) => BoardShell(
            location: state.uri.path,
            child: AppScaffold(title: 'tela: ${state.uri.path}', body: const SizedBox()),
          ),
        ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: LionsTheme.light,
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
          child: child!,
        ),
        routerConfig: router,
      ),
    ),
  );
  if (reduceMotion) {
    await tester.pump();
  } else {
    await tester.pumpAndSettle();
  }
  return router;
}

String get _versionLine => memberVersionText(version: AppConfig.appVersion, sha: AppConfig.commitSha);

int _markedTab(WidgetTester tester) => tester.widget<AppNavigationBar>(find.byKey(BoardShellKeys.bar)).selectedIndex;

void main() {
  late _FakeAuth auth;

  setUp(() => auth = _FakeAuth());

  group('BoardProfilePage', () {
    // REQ-106 C1: the president, app on 1.2.0 (45) · 81232bc, taps Perfil: 3 items, 1 Sair button and the version
    testWidgets('should show three items, sign out and the version', (tester) async {
      await _pumpPage(tester, auth);

      for (final (key, label) in [
        (BoardProfileKeys.activityTypes, S.activityTypesTitle),
        (BoardProfileKeys.accesses, S.accessTitle),
        (BoardProfileKeys.closeYear, S.closeYear),
      ]) {
        expect(
          find.descendant(of: find.byKey(key), matching: find.text(label)),
          findsOneWidget,
          reason: label,
        );
      }
      expect(S.activityTypesTitle, 'Tipos de evento');
      expect(S.accessTitle, 'Quem tem acesso');
      expect(S.closeYear, 'Encerrar o ano');
      expect(find.byKey(BoardProfileKeys.signOut), findsOneWidget);
      expect(find.textContaining(S.signOut), findsOneWidget);
      // The same version line of the member profile (REQ-089).
      expect(find.byType(ProfileVersionText), findsOneWidget);
      expect(find.text(_versionLine), findsOneWidget);
      expect(find.byKey(AppScaffoldKeys.backButton), findsNothing);
      expect(_markedTab(tester), BoardTab.profile.index);
    });

    // REQ-106 C2: each item opens its screen with Perfil marked, and the arrow returns to Perfil
    for (final (key, route) in [
      (BoardProfileKeys.activityTypes, Routes.activityTypes),
      (BoardProfileKeys.accesses, Routes.accesses),
      (BoardProfileKeys.closeYear, Routes.closeYear),
    ]) {
      testWidgets('should push $route when tapping its item', (tester) async {
        await _pumpPage(tester, auth);

        await tester.tap(find.byKey(key));
        await tester.pumpAndSettle();

        expect(find.text('tela: $route'), findsOneWidget);
        expect(_markedTab(tester), BoardTab.profile.index);

        await tester.tap(find.byKey(AppScaffoldKeys.backButton));
        await tester.pumpAndSettle();

        expect(find.byKey(BoardProfileKeys.page), findsOneWidget);
      });
    }

    // REQ-106 C3: the president taps Sair: back to sign in, with 0 bars
    testWidgets('should sign out and go to the sign-in screen', (tester) async {
      await _pumpPage(tester, auth);

      await tester.tap(find.byKey(BoardProfileKeys.signOut));
      await tester.pumpAndSettle();

      expect(auth.signOuts, 1);
      expect(find.text(_signInScreen), findsOneWidget);
      expect(find.byKey(BoardShellKeys.bar), findsNothing);
    });

    // Double tap on Sair: the button is disabled with "Saindo...", 1 sign out
    testWidgets('should sign out once when tapping Sair twice', (tester) async {
      auth.held = Completer<Result<void>>();
      await _pumpPage(tester, auth);

      await tester.tap(find.byKey(BoardProfileKeys.signOut));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(BoardProfileKeys.signOut), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(auth.signOuts, 1);
      expect(find.textContaining(S.signingOut), findsOneWidget);
      expect(
        tester
            .widget<ButtonStyleButton>(
              find.descendant(
                of: find.byKey(BoardProfileKeys.signOut),
                matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
              ),
            )
            .enabled,
        isFalse,
      );

      auth.held!.complete(const Result<void>.success(null));
      await tester.pumpAndSettle();

      expect(find.text(_signInScreen), findsOneWidget);
    });

    // Reduce motion: the profile is complete right away
    testWidgets('should show the final state at once when reduce motion is on', (tester) async {
      await _pumpPage(tester, auth, reduceMotion: true);

      expect(find.text(S.activityTypesTitle), findsOneWidget);
      expect(find.textContaining(S.signOut), findsOneWidget);
      expect(find.text(_versionLine), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });

    // A 360 px screen with the text at 200%: nothing cut or overlapping
    testWidgets('should fit 360 px with the text at 200%', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _pumpPage(tester, auth);

      expect(tester.takeException(), isNull);
    });
  });
}
