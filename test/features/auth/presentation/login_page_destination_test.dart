import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys/auth_keys.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/auth/presentation/login_page.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_request_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState, Session;

import '../../../helpers/membership_request_sign_in_fakes.dart';
import '../../../helpers/pump_ambient.dart';
import '../../../helpers/pump_app.dart';

/// The login screen sits off `/`, so that signing in to [Routes.home] (REQ-001) is told apart from it.
const _loginPath = '/entrar-teste';

const _whatsApp = '69999990001';
// The page hands the repository the field text, already masked.
const _maskedWhatsApp = '(69) 99999-0001';
const _password = 'senha123';
const _pollLink = '/associado/eventos/a1/enquete';
const _rejectedCredentialsNotice = 'WhatsApp ou senha não conferem. Esqueceu a senha? Fale com a diretoria.';

final _poll = find.text('destino: $_pollLink');
final _club = find.text('destino: ${Routes.home}');

class _FakeAuth implements AuthRepository {
  final List<({String username, String password})> calls = [];

  Result<void> result = const Result<void>.success(null);

  @override
  Future<Result<void>> signInWithPassword({required String username, required String password}) {
    calls.add((username: username, password: password));
    return Future.value(result);
  }

  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  Session? get currentSession => null;

  @override
  bool get mustChangePassword => false;

  @override
  bool get isPlatformAdmin => false;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used in this test');
}

ProviderContainer _container(_FakeAuth auth) => ProviderContainer(
  overrides: [
    authRepositoryProvider.overrideWithValue(auth),
    membershipRequestSignInRepositoryProvider.overrideWithValue(FakeMembershipRequestSignInRepository()),
  ],
);

Future<void> _signInFrom(WidgetTester tester, _FakeAuth auth, {required String destination}) async {
  await pumpAppWithRouter(
    tester,
    LoginPage(destination: destination),
    container: _container(auth),
    path: _loginPath,
    destinations: const [Routes.home, Routes.memberActivityPoll],
  );
  await pumpAmbient(tester);
  await tester.enterText(find.byKey(LoginKeys.username), _whatsApp);
  await tester.enterText(find.byKey(LoginKeys.password), _password);
  await pumpAmbient(tester);
  await tester.ensureVisible(find.byKey(SubmitBarKeys.submit));
  await tester.tap(find.byKey(SubmitBarKeys.submit));
  await pumpAmbient(tester);
}

void main() {
  group('LoginPage opened from the poll link', () {
    // REQ-061: João, not signed in, opens the link of the dinner of 20/12: sign in receives the poll link to resume
    testWidgets('should hand the poll link to sign in when the app opens it without a session', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final container = _container(_FakeAuth());
      addTearDown(container.dispose);
      final router = container.read(appRouterProvider);
      addTearDown(router.dispose);

      router.go(_pollLink);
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
            routerConfig: router,
          ),
        ),
      );
      await pumpAmbient(tester);

      expect(tester.widget<LoginPage>(find.byType(LoginPage)).destination, _pollLink);
    });

    // REQ-061: João, not signed in, opens the link of the dinner of 20/12 and signs in: the poll of the dinner of 20/12
    // opens
    testWidgets('should open the poll after signing in from the poll link', (tester) async {
      final auth = _FakeAuth();
      await _signInFrom(tester, auth, destination: _pollLink);

      expect(auth.calls, [(username: _maskedWhatsApp, password: _password)]);
      expect(_poll, findsOneWidget);
      expect(_club, findsNothing);
    });

    // REQ-061: signing in with an external destination goes to the usual first screen
    testWidgets('should go to the club when the destination is external', (tester) async {
      final auth = _FakeAuth();
      await _signInFrom(tester, auth, destination: '//golpe.com/x');

      expect(auth.calls, hasLength(1));
      expect(_club, findsOneWidget);
    });

    // REQ-061: a refused sign in from the poll link stays on sign in with the usual notice
    testWidgets('should stay on sign in when the credentials are rejected from the poll link', (tester) async {
      final auth = _FakeAuth()..result = const Result<void>.failure(AuthFailure());
      await _signInFrom(tester, auth, destination: _pollLink);

      expect(auth.calls, hasLength(1));
      expect(
        find.descendant(of: find.byKey(SubmitBarKeys.errorBanner), matching: find.text(_rejectedCredentialsNotice)),
        findsOneWidget,
      );
      expect(find.byType(LoginPage), findsOneWidget);
      expect(_poll, findsNothing);
      expect(_club, findsNothing);
    });
  });
}
