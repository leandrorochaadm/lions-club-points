import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys/auth_keys.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/auth/presentation/login_page.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_request_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/membership_request_sign_in_fakes.dart';
import '../../../helpers/pump_ambient.dart';
import '../../../helpers/pump_app.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';

/// The login screen sits off `/`, so that signing in to [Routes.home] (REQ-001) is told apart from it.
const _loginPath = '/entrar-teste';

const _username = 'secretario.jp';
const _password = 'senhaantiga';
const _rejectedCredentialsNotice = 'WhatsApp ou senha não conferem. Esqueceu a senha? Fale com a diretoria.';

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
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used in this test');
}

Future<void> _signIn(WidgetTester tester, _FakeAuth auth, FakeMembershipRequestSignInRepository requests) async {
  final container = ProviderContainer(
    overrides: [
      authRepositoryProvider.overrideWithValue(auth),
      membershipRequestSignInRepositoryProvider.overrideWithValue(requests),
    ],
  );
  await pumpAppWithRouter(
    tester,
    const LoginPage(),
    container: container,
    path: _loginPath,
    destinations: const [Routes.home],
  );
  await pumpAmbient(tester);
  await tester.enterText(find.byKey(LoginKeys.username), _username);
  await tester.enterText(find.byKey(LoginKeys.password), _password);
  await pumpAmbient(tester);
  await tester.ensureVisible(find.byKey(SubmitBarKeys.submit));
  await tester.tap(find.byKey(SubmitBarKeys.submit));
}

String _typedUsername(WidgetTester tester) => tester
    .widget<EditableText>(find.descendant(of: find.byKey(LoginKeys.username), matching: find.byType(EditableText)))
    .controller
    .text;

void main() {
  group('LoginPage with the old username of the board', () {
    // REQ-072: the secretary with no WhatsApp saved yet signs in with "secretario.jp": gets in, 1 accepted sign in
    testWidgets('should sign in with the old username when the board member has no WhatsApp yet', (tester) async {
      final auth = _FakeAuth();
      final requests = FakeMembershipRequestSignInRepository();
      await _signIn(tester, auth, requests);
      await tester.pump();

      expect(_typedUsername(tester), _username);

      await pumpAmbient(tester);

      expect(auth.calls, [(username: _username, password: _password)]);
      expect(_club, findsOneWidget);
    });

    // REQ-072: after saving the WhatsApp, the secretary tries to sign in with "secretario.jp": rejected, 0 sign-ins,
    // notice "WhatsApp ou senha não conferem"
    testWidgets('should show the REQ-004 notice when the old username is rejected', (tester) async {
      final auth = _FakeAuth()..result = const Result<void>.failure(AuthFailure());
      final requests = FakeMembershipRequestSignInRepository();
      await _signIn(tester, auth, requests);
      await pumpAmbient(tester);

      expect(auth.calls, [(username: _username, password: _password)]);
      expect(
        find.descendant(of: find.byKey(SubmitBarKeys.errorBanner), matching: find.text(_rejectedCredentialsNotice)),
        findsOneWidget,
      );
      expect(_typedUsername(tester), _username);
      expect(requests.calls, isEmpty);
      expect(_club, findsNothing);
    });
  });
}
