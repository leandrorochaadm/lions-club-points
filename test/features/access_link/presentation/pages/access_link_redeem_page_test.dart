import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/validators.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/redeem_access_link.dart';
import 'package:lions_club_points/features/access_link/presentation/pages/access_link_redeem_page.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance;

import '../../../../helpers/access_link_redemption_fakes.dart';
import '../../../../helpers/club_lookup_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _whatsApp = '(69) 99999-0001';
const _digits = '69999990001';
const _password = 'abcdefgh';

const ({String token, String whatsApp, String password}) _redemption = (
  token: 'tok',
  whatsApp: _digits,
  password: _password,
);
const ({String username, String password}) _signIn = (username: _digits, password: _password);

// REQ-015, REQ-072: saving goes home, where the guard picks the first screen of each account.
final _markAttendance = find.text('destino: ${Routes.home}');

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

Future<void> _pumpPage(
  WidgetTester tester,
  FakeAccessLinkRedemptionRepository redemption,
  _FakeAuth auth, {
  String? token = 'tok',
}) async {
  await pumpAppWithRouter(
    tester,
    AccessLinkRedeemPage(token: token),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        redeemAccessLinkProvider.overrideWithValue(RedeemAccessLink(redemption)),
        authRepositoryProvider.overrideWithValue(auth),
      ],
    ),
    path: Routes.accessLink,
    destinations: [Routes.home],
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Finder _input(Key field) => find.descendant(of: find.byKey(field), matching: find.byType(EditableText));

Future<void> _type(WidgetTester tester, Key field, String text) async {
  await tester.ensureVisible(find.byKey(field));
  await tester.pumpAndSettle();
  await tester.enterText(_input(field), text);
  await tester.pumpAndSettle();
}

Future<void> _fill(
  WidgetTester tester, {
  String whatsApp = _whatsApp,
  String password = _password,
  String? passwordConfirmation,
}) async {
  await _type(tester, AccessLinkRedeemKeys.whatsApp, whatsApp);
  await _type(tester, AccessLinkRedeemKeys.password, password);
  await _type(tester, AccessLinkRedeemKeys.passwordConfirmation, passwordConfirmation ?? password);
}

Future<void> _send(WidgetTester tester) => tapVisible(tester, SubmitBarKeys.submit);

Finder _warning(Key field, String message) => find.descendant(of: find.byKey(field), matching: find.text(message));

Finder _banner(String message) =>
    find.descendant(of: find.byKey(SubmitBarKeys.errorBanner), matching: find.text(message));

bool _isObscured(WidgetTester tester, Key field) => tester.widget<EditableText>(_input(field)).obscureText;

/// What each `finishAutofillContext` call asked for (`false` = do not save).
List<Object?> _autofillResets(WidgetTester tester) => tester.testTextInput.log
    .where((call) => call.method == 'TextInput.finishAutofillContext')
    .map((call) => call.arguments)
    .toList();

void main() {
  group('AccessLinkRedeemPage', () {
    // REQ-015 C1: the access link of João Silva, with 120 points, saved with (69) 99999-0001 and an 8 character password: João gets in and sees 120 points
    testWidgets('should redeem, sign in and go to the mark part when the form is valid', (tester) async {
      final redemption = FakeAccessLinkRedemptionRepository();
      final auth = _FakeAuth();
      await _pumpPage(tester, redemption, auth);
      expect(find.text(S.accessLinkRedeemTitle), findsOneWidget);
      expect(find.text('Criar senha pelo link'), findsOneWidget);
      await _fill(tester);

      await _send(tester);

      expect(redemption.calls, [_redemption]);
      expect(auth.calls, [_signIn]);
      expect(_markAttendance, findsOneWidget);
    });

    // REQ-010: password "abcdefghi" with 9 characters, repeated: 1 access saved
    testWidgets('should redeem when the password has 9 characters', (tester) async {
      final redemption = FakeAccessLinkRedemptionRepository();
      final auth = _FakeAuth();
      await _pumpPage(tester, redemption, auth);
      await _fill(tester, password: 'abcdefghi');

      await _send(tester);

      expect(redemption.calls, [(token: 'tok', whatsApp: _digits, password: 'abcdefghi')]);
      expect(_markAttendance, findsOneWidget);
    });

    // REQ-010: password "abcdefg" with 7 characters: 0 accesses saved, short password warning
    testWidgets('should show the short password warning and not redeem when the password has 7 characters', (
      tester,
    ) async {
      final redemption = FakeAccessLinkRedemptionRepository();
      final auth = _FakeAuth();
      await _pumpPage(tester, redemption, auth);
      await _fill(tester, password: 'abcdefg');

      await _send(tester);

      expect(redemption.calls, isEmpty);
      expect(auth.calls, isEmpty);
      expect(_warning(AccessLinkRedeemKeys.password, S.memberPasswordTooShort), findsOneWidget);
      expect(find.text('A senha precisa ter pelo menos 8 caracteres.'), findsOneWidget);
      expect(find.text(S.memberPasswordsDoNotMatch), findsNothing);
      expect(_markAttendance, findsNothing);
    });

    // REQ-010: password "abcdefgh" and repeated password "abcdefgx": 0 accesses saved, warning "As senhas não são iguais."
    testWidgets('should show the mismatch warning and not redeem when the passwords differ', (tester) async {
      final redemption = FakeAccessLinkRedemptionRepository();
      final auth = _FakeAuth();
      await _pumpPage(tester, redemption, auth);
      await _fill(tester, passwordConfirmation: 'abcdefgx');

      await _send(tester);

      expect(redemption.calls, isEmpty);
      expect(auth.calls, isEmpty);
      expect(_warning(AccessLinkRedeemKeys.passwordConfirmation, S.memberPasswordsDoNotMatch), findsOneWidget);
      expect(find.text('As senhas não são iguais.'), findsOneWidget);
      expect(find.text(S.memberPasswordTooShort), findsNothing);
    });

    // REQ-010: empty WhatsApp, and WhatsApp "99999-0001" without area code: 0 accesses saved, warning on the field
    testWidgets('should not redeem when the WhatsApp is missing or has no area code', (tester) async {
      final redemption = FakeAccessLinkRedemptionRepository();
      final auth = _FakeAuth();
      await _pumpPage(tester, redemption, auth);
      await _fill(tester, whatsApp: '');

      await _send(tester);

      expect(redemption.calls, isEmpty);
      expect(_warning(AccessLinkRedeemKeys.whatsApp, Validators.whatsApp('')!), findsOneWidget);

      await _type(tester, AccessLinkRedeemKeys.whatsApp, '99999-0001');
      await _send(tester);

      expect(redemption.calls, isEmpty);
      expect(auth.calls, isEmpty);
      expect(_warning(AccessLinkRedeemKeys.whatsApp, Validators.whatsApp('99999-0001')!), findsOneWidget);
    });

    // REQ-012: the WhatsApp is already in use by another access: 0 accesses saved, number in use warning
    testWidgets('should show the in-use warning on the WhatsApp field when the number is taken', (tester) async {
      final redemption = FakeAccessLinkRedemptionRepository()
        ..result = const Result.success(AccessLinkRedeemOutcome.whatsAppInUse);
      final auth = _FakeAuth();
      await _pumpPage(tester, redemption, auth);
      await _fill(tester);
      tester.testTextInput.log.clear();

      await _send(tester);

      expect(redemption.calls, [_redemption]);
      expect(auth.calls, isEmpty);
      expect(_warning(AccessLinkRedeemKeys.whatsApp, S.whatsAppInUse), findsOneWidget);
      expect(find.text('Este WhatsApp já está em uso. Use outro número ou fale com a diretoria.'), findsOneWidget);
      expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
      expect(_autofillResets(tester), contains(false));
      expect(_autofillResets(tester), isNot(contains(true)));
      expect(_markAttendance, findsNothing);

      await _type(tester, AccessLinkRedeemKeys.whatsApp, '(69) 99999-0005');

      expect(find.text(S.whatsAppInUse), findsNothing);
    });

    // REQ-015: the access link was already used or cancelled: 0 entries, link not valid notice
    testWidgets('should show the link not valid notice when the link was already used', (tester) async {
      final redemption = FakeAccessLinkRedemptionRepository()
        ..result = const Result.success(AccessLinkRedeemOutcome.linkNotValid);
      final auth = _FakeAuth();
      await _pumpPage(tester, redemption, auth);
      await _fill(tester);

      await _send(tester);

      expect(redemption.calls, [_redemption]);
      expect(auth.calls, isEmpty);
      expect(_banner(S.accessLinkNotValid), findsOneWidget);
      expect(find.text('Este link não vale mais. Peça um novo à diretoria.'), findsOneWidget);
      expect(_markAttendance, findsNothing);
    });

    // REQ-015: the address has no token: an empty token is sent and the link is not valid
    testWidgets('should send an empty token when the link has none', (tester) async {
      final redemption = FakeAccessLinkRedemptionRepository()
        ..result = const Result.success(AccessLinkRedeemOutcome.linkNotValid);
      final auth = _FakeAuth();
      await _pumpPage(tester, redemption, auth, token: null);
      await _fill(tester);

      await _send(tester);

      expect(redemption.calls, [(token: '', whatsApp: _digits, password: _password)]);
      expect(auth.calls, isEmpty);
      expect(_banner(S.accessLinkNotValid), findsOneWidget);
    });

    // REQ-015: no internet when saving: 0 entries, failure banner, a new tap tries to save again
    testWidgets('should show the network failure and allow retry when redeem fails', (tester) async {
      final redemption = FakeAccessLinkRedemptionRepository()..result = const Result.failure(NetworkFailure());
      final auth = _FakeAuth();
      await _pumpPage(tester, redemption, auth);
      await _fill(tester);

      await _send(tester);

      expect(redemption.calls, [_redemption]);
      expect(auth.calls, isEmpty);
      expect(_banner(const NetworkFailure().message), findsOneWidget);

      redemption.result = const Result.success(AccessLinkRedeemOutcome.redeemed);
      await _send(tester);

      expect(redemption.calls, [_redemption, _redemption]);
      expect(auth.calls, [_signIn]);
      expect(_markAttendance, findsOneWidget);
    });

    // REQ-015: the access was saved but signing in failed: a new tap only signs in again, without using the link twice
    testWidgets('should only sign in again when the access was saved but sign in failed', (tester) async {
      final redemption = FakeAccessLinkRedemptionRepository();
      final auth = _FakeAuth()..result = const Result<void>.failure(AuthFailure());
      await _pumpPage(tester, redemption, auth);
      await _fill(tester);

      await _send(tester);

      expect(redemption.calls, [_redemption]);
      expect(auth.calls, [_signIn]);
      expect(_banner(const AuthFailure().message), findsOneWidget);
      expect(_markAttendance, findsNothing);

      auth.result = const Result<void>.failure(NetworkFailure());
      await _send(tester);

      expect(redemption.calls, [_redemption]);
      expect(auth.calls, [_signIn, _signIn]);
      expect(_banner(const NetworkFailure().message), findsOneWidget);
      expect(_markAttendance, findsNothing);

      auth.result = const Result<void>.success(null);
      await _send(tester);

      expect(redemption.calls, [_redemption]);
      expect(auth.calls, [_signIn, _signIn, _signIn]);
      expect(_markAttendance, findsOneWidget);
    });

    // REQ-015: double tap while the access is being saved: 1 save, button disabled and spinning until it ends
    testWidgets('should redeem once when the button is tapped twice', (tester) async {
      final held = Completer<Result<AccessLinkRedeemOutcome>>();
      final redemption = FakeAccessLinkRedemptionRepository()..held = held;
      final auth = _FakeAuth();
      await _pumpPage(tester, redemption, auth);
      await _fill(tester);

      await tester.tap(find.byKey(SubmitBarKeys.submit));
      await tester.tap(find.byKey(SubmitBarKeys.submit));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      final button = find.descendant(of: find.byKey(SubmitBarKeys.submit), matching: find.byType(ElevatedButton));
      expect(redemption.calls, hasLength(1));
      expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
      expect(find.descendant(of: button, matching: find.byType(CircularProgressIndicator)), findsOneWidget);

      held.complete(const Result.success(AccessLinkRedeemOutcome.redeemed));
      await tester.pumpAndSettle();

      expect(redemption.calls, hasLength(1));
      expect(auth.calls, [_signIn]);
      expect(_markAttendance, findsOneWidget);
    });

    // REQ-015: a failed save and each tap on the eye of the passwords reset the browser autofill without saving
    testWidgets('should reset autofill on error and on each eye tap', (tester) async {
      final redemption = FakeAccessLinkRedemptionRepository()..result = const Result.failure(NetworkFailure());
      await _pumpPage(tester, redemption, _FakeAuth());
      await _fill(tester);
      tester.testTextInput.log.clear();

      await _send(tester);

      expect(_autofillResets(tester), contains(false));
      expect(_autofillResets(tester), isNot(contains(true)));

      const eyes = [
        (field: AccessLinkRedeemKeys.password, toggle: AccessLinkRedeemKeys.togglePassword),
        (field: AccessLinkRedeemKeys.passwordConfirmation, toggle: AccessLinkRedeemKeys.togglePasswordConfirmation),
      ];
      for (final eye in eyes) {
        for (final obscuredAfterTap in [false, true]) {
          tester.testTextInput.log.clear();

          await tapVisible(tester, eye.toggle);

          expect(_isObscured(tester, eye.field), obscuredAfterTap);
          expect(_autofillResets(tester), [false]);
        }
      }
    });

    // REQ-015: the screen asks for WhatsApp, password and repeated password, which appear in sequence
    testWidgets('should wrap the three fields in staggered entrances', (tester) async {
      await _pumpPage(tester, FakeAccessLinkRedemptionRepository(), _FakeAuth());

      const fields = [
        AccessLinkRedeemKeys.whatsApp,
        AccessLinkRedeemKeys.password,
        AccessLinkRedeemKeys.passwordConfirmation,
      ];
      final indexes = <int>[];
      for (final field in fields) {
        final entrance = find.ancestor(of: find.byKey(field), matching: find.byType(StaggeredEntrance));
        expect(entrance, findsOneWidget);
        expect(tester.widget<StaggeredEntrance>(entrance).enabled, isTrue);
        indexes.add(tester.widget<StaggeredEntrance>(entrance).index);
      }
      expect(indexes, [0, 1, 2]);
    });
  });
}
