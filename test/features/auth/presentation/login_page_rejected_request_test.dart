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

const _rejectedRequestNotice = 'Seu cadastro foi recusado. Fale com a diretoria do seu clube.';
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
  await pumpAppWithRouter(tester, const LoginPage(), container: container, destinations: const ['/clube']);
  await pumpAmbient(tester);
}

Future<void> _fillCredentials(WidgetTester tester) async {
  await tester.enterText(find.byKey(LoginKeys.username), '(69) 99999-0004');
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
  group('LoginPage with a rejected membership request', () {
    // REQ-003: Carlos, rejected, signs in with WhatsApp (69) 99999-0004 and the right password: stays on the sign in
    // screen, 0 sign-ins, rejected request notice
    testWidgets('should show the rejected request notice and stay when the request was rejected', (tester) async {
      final auth = _FakeAuth();
      final requests = FakeMembershipRequestSignInRepository()
        ..result = const Result.success(MembershipRequestStatus.rejected);
      await _pumpLogin(tester, auth, requests);

      await _signIn(tester);

      expect(auth.signInCalls, 1);
      expect(requests.calls, [(whatsApp: '69999990004', password: 'abcdefgh')]);
      expect(_inBanner(_rejectedRequestNotice), findsOneWidget);
      expect(find.text(S.signInRejected), findsNothing);
      expect(find.text(S.signInRequestPending), findsNothing);
      expect(find.byKey(LoginKeys.username), findsOneWidget);
      expect(find.text('destino: /clube'), findsNothing);
      expect(_autofillResets(tester), [false]);
    });

    // REQ-003: wrong password for the rejected request: the REQ-004 notice stays
    testWidgets('should keep the REQ-004 notice when the rejected request does not match', (tester) async {
      final auth = _FakeAuth();
      final requests = FakeMembershipRequestSignInRepository()..result = const Result.success(null);
      await _pumpLogin(tester, auth, requests);

      await _signIn(tester);

      expect(requests.calls, hasLength(1));
      expect(_inBanner(_rejectedCredentialsNotice), findsOneWidget);
      expect(find.text(_rejectedRequestNotice), findsNothing);
      expect(find.text('destino: /clube'), findsNothing);
    });

    // REQ-003: Entrar tapped twice until the check answers rejected: 1 sign in, 1 check, locked until the answer
    testWidgets('should keep Entrar locked until the rejected request check answers', (tester) async {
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

      requests.held!.complete(const Result.success(MembershipRequestStatus.rejected));
      await pumpAmbient(tester);

      expect(_inBanner(_rejectedRequestNotice), findsOneWidget);
      expect(find.text('destino: /clube'), findsNothing);
    });
  });
}
