import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/auth_keys.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/auth/data/demo_account.dart';
import 'package:lions_club_points/features/auth/presentation/login_page.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_request_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthState;

import '../../../helpers/membership_request_sign_in_fakes.dart';
import '../../../helpers/pump_ambient.dart';
import '../../../helpers/pump_app.dart';

const _loginPath = '/entrar-teste';

final _home = find.text('destino: ${Routes.home}');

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
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used in this test');
}

Future<void> _tapDemo(WidgetTester tester, _FakeAuth auth) async {
  await pumpAppWithRouter(
    tester,
    const LoginPage(),
    container: ProviderContainer(
      overrides: [
        authRepositoryProvider.overrideWithValue(auth),
        membershipRequestSignInRepositoryProvider.overrideWithValue(FakeMembershipRequestSignInRepository()),
      ],
    ),
    path: _loginPath,
    destinations: const [Routes.home],
  );
  await pumpAmbient(tester);
  await tester.ensureVisible(find.byKey(LoginKeys.demo));
  await tester.tap(find.byKey(LoginKeys.demo));
  await pumpAmbient(tester);
}

void main() {
  group('LoginPage demo button', () {
    testWidgets('should show the demo button', (tester) async {
      await _tapDemo(tester, _FakeAuth()..result = const Result<void>.failure(AuthFailure()));

      // The icon sits in the same rich text as the label.
      expect(find.textContaining(S.demoSignIn), findsOneWidget);
    });

    testWidgets('should sign in with the demo account, with the fields empty, and open the home', (tester) async {
      final auth = _FakeAuth();
      await _tapDemo(tester, auth);

      expect(auth.calls, [(username: DemoAccount.login, password: DemoAccount.password)]);
      expect(_home, findsOneWidget);
    });

    testWidgets('should stay on sign in with the notice when the demo sign in fails', (tester) async {
      final auth = _FakeAuth()..result = const Result<void>.failure(AuthFailure());
      await _tapDemo(tester, auth);

      expect(auth.calls, hasLength(1));
      expect(find.byKey(SubmitBarKeys.errorBanner), findsOneWidget);
      expect(find.byType(LoginPage), findsOneWidget);
      expect(_home, findsNothing);
    });
  });
}
