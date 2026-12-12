import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys/auth_keys.dart';
import 'package:lions_club_points/core/ui/keys/core_keys.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/auth/presentation/login_page.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_request_providers.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/membership_request_sign_in_fakes.dart';
import '../../../helpers/pump_ambient.dart';
import '../../../helpers/pump_app.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';

/// The login screen sits off `/`, so that signing in to [Routes.home] (REQ-001) is told apart from it.
const _loginPath = '/entrar-teste';

const _pendingNotice = 'Seu cadastro ainda está aguardando a aprovação da diretoria.';
const _rejectedCredentialsNotice = 'WhatsApp ou senha não conferem. Esqueceu a senha? Fale com a diretoria.';

class _FakeAuth implements AuthRepository {
  Result<void> result = const Result<void>.failure(AuthFailure());

  int signInCalls = 0;

  @override
  Future<Result<void>> signInWithPassword({required String username, required String password}) {
    signInCalls++;
    return Future.value(result);
  }

  @override
  Stream<AuthState> get changes => const Stream<AuthState>.empty();

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used in this test');
}

Future<void> _pumpLogin(WidgetTester tester, _FakeAuth auth, FakeMembershipRequestSignInRepository requests) async {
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
}

Future<void> _fillCredentials(WidgetTester tester) async {
  await tester.enterText(find.byKey(LoginKeys.username), '(69) 99999-0001');
  await tester.enterText(find.byKey(LoginKeys.password), 'abcdefgh');
}

Future<void> _signIn(WidgetTester tester) async {
  await _fillCredentials(tester);
  await tester.tap(find.byKey(SubmitBarKeys.submit));
  await pumpAmbient(tester);
}

Finder _inBanner(String text) => find.descendant(of: find.byKey(SubmitBarKeys.errorBanner), matching: find.text(text));

/// What each `finishAutofillContext` call asked for (`false` = do not save).
List<Object?> _autofillResets(WidgetTester tester) => tester.testTextInput.log
    .where((call) => call.method == 'TextInput.finishAutofillContext')
    .map((call) => call.arguments)
    .toList();

void main() {
  group('LoginPage with a membership request', () {
    // REQ-002: João finished signing up on the night of 12/03 and tries to sign in on 12/04 before the approval: stays
    // on the sign in screen, 0 sign-ins, awaiting approval notice
    testWidgets('should show the pending request notice and stay when the request awaits approval', (tester) async {
      final auth = _FakeAuth();
      final requests = FakeMembershipRequestSignInRepository()
        ..result = const Result.success(MembershipRequestStatus.pending);
      await _pumpLogin(tester, auth, requests);

      await _signIn(tester);

      expect(auth.signInCalls, 1);
      expect(requests.calls, [(whatsApp: '69999990001', password: 'abcdefgh')]);
      expect(_inBanner(_pendingNotice), findsOneWidget);
      expect(find.text(S.signInRejected), findsNothing);
      expect(find.byKey(LoginKeys.username), findsOneWidget);
      expect(find.text('destino: ${Routes.home}'), findsNothing);
      expect(_autofillResets(tester), [false]);
    });

    // REQ-002: wrong password for the request, or a number without request: the REQ-004 notice stays
    testWidgets('should keep the REQ-004 notice when no pending request matches', (tester) async {
      final auth = _FakeAuth();
      final requests = FakeMembershipRequestSignInRepository()..result = const Result.success(null);
      await _pumpLogin(tester, auth, requests);

      await _signIn(tester);

      expect(requests.calls, hasLength(1));
      expect(_inBanner(_rejectedCredentialsNotice), findsOneWidget);
      expect(find.text(_pendingNotice), findsNothing);
      expect(find.text('destino: ${Routes.home}'), findsNothing);
    });

    // REQ-002: the request check fails (no internet, server error): the REQ-004 notice stays
    testWidgets('should keep the REQ-004 notice when the request check fails', (tester) async {
      final auth = _FakeAuth();
      final requests = FakeMembershipRequestSignInRepository()..result = const Result.failure(NetworkFailure());
      await _pumpLogin(tester, auth, requests);

      await _signIn(tester);

      expect(requests.calls, hasLength(1));
      expect(_inBanner(_rejectedCredentialsNotice), findsOneWidget);
      expect(find.text(const NetworkFailure().message), findsNothing);
      expect(find.text('destino: ${Routes.home}'), findsNothing);
    });

    // REQ-002: an accepted sign in does not check the request
    testWidgets('should not check the request when sign in succeeds', (tester) async {
      final auth = _FakeAuth()..result = const Result<void>.success(null);
      final requests = FakeMembershipRequestSignInRepository();
      await _pumpLogin(tester, auth, requests);

      await _signIn(tester);

      expect(requests.calls, isEmpty);
      expect(find.text('destino: ${Routes.home}'), findsOneWidget);
    });

    // REQ-002: a network failure on sign in does not check the request
    testWidgets('should not check the request on a network failure', (tester) async {
      final auth = _FakeAuth()..result = const Result<void>.failure(NetworkFailure());
      final requests = FakeMembershipRequestSignInRepository()
        ..result = const Result.success(MembershipRequestStatus.pending);
      await _pumpLogin(tester, auth, requests);

      await _signIn(tester);

      expect(requests.calls, isEmpty);
      expect(_inBanner(const NetworkFailure().message), findsOneWidget);
      expect(find.text(_pendingNotice), findsNothing);
    });

    // REQ-002: Entrar tapped twice during the sign in and the check: 1 sign in, 1 check, locked until the check answers
    testWidgets('should keep Entrar locked until the request check answers', (tester) async {
      final auth = _FakeAuth();
      final requests = FakeMembershipRequestSignInRepository()..held = Completer<Result<MembershipRequestStatus?>>();
      await _pumpLogin(tester, auth, requests);

      await _fillCredentials(tester);
      await tester.tap(find.byKey(SubmitBarKeys.submit));
      await tester.pump();
      await tester.pump();
      await tester.tap(find.byKey(SubmitBarKeys.submit), warnIfMissed: false);
      await tester.pump();

      expect(auth.signInCalls, 1);
      expect(requests.calls, hasLength(1));
      expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
      expect(
        tester
            .widget<TextButton>(
              find.descendant(of: find.byKey(SubmitBarKeys.submit), matching: find.byType(TextButton)),
            )
            .onPressed,
        isNull,
      );

      requests.held!.complete(const Result.success(MembershipRequestStatus.pending));
      await pumpAmbient(tester);

      expect(_inBanner(_pendingNotice), findsOneWidget);
      expect(find.text('destino: ${Routes.home}'), findsNothing);
    });
  });
}
