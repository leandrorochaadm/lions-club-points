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
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/version_label.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/member_profile_page.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/my_access_page.dart';
import 'package:lions_club_points/features/member_access/presentation/widgets/member_shell.dart';
import 'package:tekton_core/tekton_core.dart' show AppButton, AppNavigationBar;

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

/// The profile inside the member bar, as the app router builds it.
Future<void> _pumpPage(WidgetTester tester, _FakeAuth auth, {bool reduceMotion = false}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [authRepositoryProvider.overrideWithValue(auth)],
  );
  addTearDown(container.dispose);

  final router = GoRouter(
    initialLocation: Routes.memberProfile,
    routes: [
      GoRoute(
        path: Routes.home,
        builder: (context, state) => Scaffold(body: Text('destino: ${state.uri.path}')),
      ),
      GoRoute(
        path: Routes.memberProfile,
        builder: (context, state) => MemberShell(location: state.uri.path, child: const MemberProfilePage()),
        routes: [
          GoRoute(
            path: 'meu-acesso',
            builder: (context, state) => MemberShell(location: state.uri.path, child: const MyAccessPage()),
          ),
        ],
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
}

String get _versionLine => memberVersionText(version: AppConfig.appVersion, sha: AppConfig.commitSha);

String _signOutLabel(WidgetTester tester) => tester.widget<AppButton>(find.byKey(MemberProfileKeys.signOut)).label;

void main() {
  late _FakeAuth auth;

  setUp(() => auth = _FakeAuth());

  group('MemberProfilePage', () {
    // REQ-089 C1: João, app on version 1.2.0, build 45, last change 81232bc, taps Perfil: sees
    // "Versão 1.2.0 (45) · 81232bc", 1 "Meu acesso" item and 1 "Sair" button
    testWidgets('should show my access, sign out and the version', (tester) async {
      await _pumpPage(tester, auth);

      expect(find.text(S.memberProfileTitle), findsWidgets);
      expect(S.memberProfileTitle, 'Perfil');
      expect(find.byKey(MemberProfileKeys.myAccess), findsOneWidget);
      expect(find.text(S.myAccessTitle), findsOneWidget);
      expect(S.myAccessTitle, 'Meu acesso');
      expect(find.byKey(MemberProfileKeys.signOut), findsOneWidget);
      expect(_signOutLabel(tester), S.signOut);
      expect(S.signOut, 'Sair');

      final version = tester.widget<SelectableText>(
        find.descendant(of: find.byKey(MemberProfileKeys.version), matching: find.byType(SelectableText)),
      );
      final theme = Theme.of(tester.element(find.byKey(MemberProfileKeys.version)));
      expect(version.data, _versionLine);
      expect(version.style?.fontSize, theme.textTheme.bodyLarge?.fontSize);
      expect(find.byKey(AppScaffoldKeys.backButton), findsNothing);
    });

    // REQ-089: "Meu acesso" opens from the profile, and its back arrow returns there
    testWidgets('should open my access from the profile', (tester) async {
      await _pumpPage(tester, auth);

      await tester.tap(find.byKey(MemberProfileKeys.myAccess));
      await tester.pumpAndSettle();

      expect(find.byKey(MyAccessKeys.page), findsOneWidget);
      expect(find.byKey(MemberShellKeys.bar), findsOneWidget);

      await tester.tap(find.byKey(AppScaffoldKeys.backButton));
      await tester.pumpAndSettle();

      expect(find.byKey(MyAccessKeys.page), findsNothing);
      expect(find.byKey(MemberProfileKeys.page), findsOneWidget);
    });

    // REQ-089 C2: João taps "Sair" on Perfil: he returns to sign in, with 0 tabs in the bar
    testWidgets('should go to sign in without the bar when tapping Sair', (tester) async {
      await _pumpPage(tester, auth);

      await tester.tap(find.byKey(MemberProfileKeys.signOut));
      await tester.pumpAndSettle();

      expect(auth.signOuts, 1);
      expect(find.text(_signInScreen), findsOneWidget);
      expect(find.byKey(MemberShellKeys.bar), findsNothing);
      expect(find.byType(AppNavigationBar), findsNothing);
    });

    // REQ-089: tapping "Sair" twice signs out only once
    testWidgets('should sign out once when tapping Sair twice', (tester) async {
      auth.held = Completer<Result<void>>();
      await _pumpPage(tester, auth);

      await tester.tap(find.byKey(MemberProfileKeys.signOut));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MemberProfileKeys.signOut), warnIfMissed: false);
      await tester.pumpAndSettle();

      expect(auth.signOuts, 1);
      expect(_signOutLabel(tester), S.signingOut);
      expect(S.signingOut, 'Saindo...');
      expect(tester.widget<AppButton>(find.byKey(MemberProfileKeys.signOut)).onPressed, isNull);

      auth.held!.complete(const Result<void>.success(null));
      await tester.pumpAndSettle();

      expect(find.text(_signInScreen), findsOneWidget);
    });

    // REQ-089: with reduced motion the profile is complete right away
    testWidgets('should show the profile without motion when reduce motion is on', (tester) async {
      await _pumpPage(tester, auth, reduceMotion: true);

      expect(find.text(S.myAccessTitle), findsOneWidget);
      expect(_signOutLabel(tester), S.signOut);
      expect(find.text(_versionLine), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
