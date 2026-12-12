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
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/preview_access_link.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/redeem_access_link.dart';
import 'package:lions_club_points/features/access_link/presentation/pages/access_link_redeem_page.dart';
import 'package:lions_club_points/features/access_link/presentation/providers/access_link_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance;
import 'package:tekton_core/tekton_core.dart' show Skeleton;

import '../../../../helpers/access_link_preview_fakes.dart';
import '../../../../helpers/access_link_redemption_fakes.dart';
import '../../../../helpers/club_lookup_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _whatsApp = '(69) 99999-0001';
const _digits = '69999990001';
const _password = 'abcdefgh';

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

/// Opens the page without waiting for it to settle: the checking spinner never does.
Future<void> _openPage(
  WidgetTester tester,
  FakeAccessLinkPreviewRepository preview,
  FakeAccessLinkRedemptionRepository redemption,
  _FakeAuth auth, {
  String? token = 'tok',
}) => pumpAppWithRouter(
  tester,
  AccessLinkRedeemPage(token: token),
  container: ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      previewAccessLinkProvider.overrideWithValue(PreviewAccessLink(preview)),
      redeemAccessLinkProvider.overrideWithValue(RedeemAccessLink(redemption)),
      authRepositoryProvider.overrideWithValue(auth),
    ],
  ),
  path: Routes.accessLink,
  destinations: [Routes.home],
);

Future<void> _pumpPage(
  WidgetTester tester,
  FakeAccessLinkPreviewRepository preview,
  FakeAccessLinkRedemptionRepository redemption,
  _FakeAuth auth, {
  String? token = 'tok',
}) async {
  await _openPage(tester, preview, redemption, auth, token: token);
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

void _expectNoForm() {
  expect(find.byKey(AccessLinkRedeemKeys.whatsApp), findsNothing);
  expect(find.byKey(AccessLinkRedeemKeys.password), findsNothing);
  expect(find.byKey(AccessLinkRedeemKeys.passwordConfirmation), findsNothing);
  expect(find.byKey(SubmitBarKeys.submit), findsNothing);
}

void _expectForm() {
  expect(find.byKey(AccessLinkRedeemKeys.whatsApp), findsOneWidget);
  expect(find.byKey(AccessLinkRedeemKeys.password), findsOneWidget);
  expect(find.byKey(AccessLinkRedeemKeys.passwordConfirmation), findsOneWidget);
  expect(find.byKey(SubmitBarKeys.submit), findsOneWidget);
  expect(find.byKey(AccessLinkRedeemKeys.notValid), findsNothing);
}

void _expectNotice() {
  expect(
    find.descendant(of: find.byKey(AccessLinkRedeemKeys.notValid), matching: find.text(S.accessLinkNotValid)),
    findsOneWidget,
  );
  expect(find.text('Este link não vale mais. Peça um novo à diretoria.'), findsOneWidget);
  expect(find.text(S.accessLinkRedeemTitle), findsOneWidget);
  _expectNoForm();
}

void main() {
  group('AccessLinkRedeemPage link check', () {
    // REQ-017: link generated at 10:00 on 03/12, used at 15:00 and opened again at 16:00: 0 accesses saved, link not valid notice
    testWidgets('should show the notice without the form when the link was used', (tester) async {
      final preview = FakeAccessLinkPreviewRepository()..result = const Result.success(AccessLinkStatus.used);
      final redemption = FakeAccessLinkRedemptionRepository();
      await _pumpPage(tester, preview, redemption, _FakeAuth());

      expect(preview.calls, ['tok']);
      expect(redemption.calls, isEmpty);
      _expectNotice();
    });

    // REQ-017: link generated at 10:00 on 03/12 and opened at 11:00 on 04/12: 0 accesses saved, link not valid notice
    testWidgets('should show the notice without the form when the link expired', (tester) async {
      final preview = FakeAccessLinkPreviewRepository()..result = const Result.success(AccessLinkStatus.expired);
      final redemption = FakeAccessLinkRedemptionRepository();
      await _pumpPage(tester, preview, redemption, _FakeAuth());

      expect(preview.calls, ['tok']);
      expect(redemption.calls, isEmpty);
      _expectNotice();
    });

    // REQ-017: link canceled by the board and opened 5 minutes later: 0 accesses saved, link not valid notice
    testWidgets('should show the notice without the form when the link was revoked', (tester) async {
      final preview = FakeAccessLinkPreviewRepository()..result = const Result.success(AccessLinkStatus.revoked);
      final redemption = FakeAccessLinkRedemptionRepository();
      await _pumpPage(tester, preview, redemption, _FakeAuth());

      expect(preview.calls, ['tok']);
      expect(redemption.calls, isEmpty);
      _expectNotice();
    });

    // REQ-017: an unknown link shows the link not valid notice without asking for WhatsApp nor password
    testWidgets('should show the notice when the link is unknown', (tester) async {
      final preview = FakeAccessLinkPreviewRepository()..result = const Result.success(null);
      final redemption = FakeAccessLinkRedemptionRepository();
      await _pumpPage(tester, preview, redemption, _FakeAuth());

      expect(preview.calls, ['tok']);
      expect(redemption.calls, isEmpty);
      _expectNotice();
    });

    // REQ-017: an address without a link shows the notice without querying nor redeeming
    testWidgets('should show the notice when the address has no link', (tester) async {
      final preview = FakeAccessLinkPreviewRepository();
      final redemption = FakeAccessLinkRedemptionRepository();
      await _pumpPage(tester, preview, redemption, _FakeAuth(), token: null);

      expect(preview.calls, isEmpty);
      expect(redemption.calls, isEmpty);
      _expectNotice();
    });

    // REQ-017: an active link shows the form with WhatsApp, password and repeated password
    testWidgets('should show the form when the link is active', (tester) async {
      final preview = FakeAccessLinkPreviewRepository();
      await _pumpPage(tester, preview, FakeAccessLinkRedemptionRepository(), _FakeAuth());

      expect(preview.calls, ['tok']);
      _expectForm();
    });

    // REQ-017: while the link is being checked nothing is asked; once it is known to be active the form appears
    testWidgets('should show the checking state until the answer arrives', (tester) async {
      final held = Completer<Result<AccessLinkStatus?>>();
      final preview = FakeAccessLinkPreviewRepository()..held = held;
      await _openPage(tester, preview, FakeAccessLinkRedemptionRepository(), _FakeAuth());
      await tester.pump(const Duration(seconds: 1));

      final checking = find.byKey(AccessLinkRedeemKeys.checking);
      expect(checking, findsOneWidget);
      expect(find.descendant(of: checking, matching: find.byType(Skeleton)), findsOneWidget);
      expect(find.descendant(of: checking, matching: find.text(S.accessLinkChecking)), findsOneWidget);
      expect(find.text('Conferindo o link...'), findsOneWidget);
      expect(find.text(S.accessLinkRedeemTitle), findsOneWidget);
      _expectNoForm();

      held.complete(const Result.success(AccessLinkStatus.active));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(preview.calls, ['tok']);
      expect(checking, findsNothing);
      _expectForm();
    });

    // REQ-017: no internet while checking the link: the form opens and the redemption decides when saving
    testWidgets('should show the form when the link cannot be checked', (tester) async {
      final preview = FakeAccessLinkPreviewRepository()..result = const Result.failure(NetworkFailure());
      final redemption = FakeAccessLinkRedemptionRepository();
      await _pumpPage(tester, preview, redemption, _FakeAuth());

      expect(preview.calls, ['tok']);
      _expectForm();

      await _fill(tester);
      await tapVisible(tester, SubmitBarKeys.submit);

      expect(redemption.calls, [(token: 'tok', whatsApp: _digits, password: _password)]);
      expect(preview.calls, ['tok']);
      expect(_markAttendance, findsOneWidget);
    });

    // REQ-017: the link not valid notice comes in with an animated switch and a staggered entrance
    testWidgets('should animate the notice in', (tester) async {
      final preview = FakeAccessLinkPreviewRepository()..result = const Result.success(AccessLinkStatus.used);
      await _pumpPage(tester, preview, FakeAccessLinkRedemptionRepository(), _FakeAuth());

      expect(
        find.ancestor(of: find.byKey(AccessLinkRedeemKeys.notValid), matching: find.byType(AnimatedSwitcher)),
        findsOneWidget,
      );
      final entrance = find.ancestor(of: find.text(S.accessLinkNotValid), matching: find.byType(StaggeredEntrance));
      expect(entrance, findsOneWidget);
      expect(tester.widget<StaggeredEntrance>(entrance).enabled, isTrue);
    });
  });
}
