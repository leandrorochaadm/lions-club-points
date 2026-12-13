import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access_deletion_outcome.dart';
import 'package:lions_club_points/features/member_access/domain/usecases/delete_my_member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/pages/my_access_page.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppButton;

import '../../../../helpers/pump_ambient.dart';
import '../../../../helpers/feedback_finders.dart';
import '../../../../helpers/member_access_deletion_fakes.dart';

const _signInScreen = 'destino: /';

const _confirmationMessage =
    'Seu WhatsApp e sua senha serão apagados, e você não vai mais conseguir entrar. '
    'Seus pontos continuam no ranking.';

/// Counts the sign outs; nothing else of the session is used by the page.
class _FakeAuth implements AuthRepository {
  int signOuts = 0;

  @override
  Future<Result<void>> signOut() async {
    signOuts++;
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName} is not used in this test');
}

Future<void> _pumpPage(
  WidgetTester tester,
  FakeMemberAccessDeletionRepository repository,
  _FakeAuth auth, {
  bool reduceMotion = false,
}) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      deleteMyMemberAccessProvider.overrideWithValue(DeleteMyMemberAccess(repository)),
      authRepositoryProvider.overrideWithValue(auth),
    ],
  );
  addTearDown(container.dispose);

  final router = GoRouter(
    initialLocation: Routes.myAccess,
    routes: [
      GoRoute(
        path: Routes.home,
        builder: (context, state) => Scaffold(body: Text('destino: ${state.uri.path}')),
      ),
      GoRoute(
        path: Routes.memberProfile,
        builder: (context, state) => Scaffold(body: Text('destino: ${state.uri.path}')),
        routes: [GoRoute(path: 'meu-acesso', builder: (context, state) => const MyAccessPage())],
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
  await tester.pumpAndSettle();
}

Future<void> _tapDelete(WidgetTester tester) async {
  await tester.tap(find.byKey(MyAccessKeys.delete));
  await tester.pumpAndSettle();
}

Finder _confirmButton() => inConfirmDialog(find.text(S.holdToDeleteMyAccess));

String _label(WidgetTester tester, Key key) => tester.widget<AppButton>(find.byKey(key)).label;

/// Lets the success check of the confirm dialog play out before it closes.
Future<void> _finishDelete(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.pump(const Duration(milliseconds: 1200));
  await tester.pumpAndSettle();
}

bool _isEnabled(WidgetTester tester, Key key) => tester.widget<AppButton>(find.byKey(key)).onPressed != null;

void main() {
  late FakeMemberAccessDeletionRepository repository;
  late _FakeAuth auth;

  setUp(() {
    repository = FakeMemberAccessDeletionRepository();
    auth = _FakeAuth();
  });

  group('MyAccessPage', () {
    // REQ-033: João taps "Apagar meu acesso" and confirms: the access is deleted and he returns to sign in
    testWidgets('should delete the access and go to sign in after confirming', (tester) async {
      await _pumpPage(tester, repository, auth);

      await _tapDelete(tester);

      expect(find.text(S.deleteMyAccessConfirmTitle), findsOneWidget);
      expect(find.text(_confirmationMessage), findsOneWidget);
      expect(S.deleteMyAccessConfirmMessage, _confirmationMessage);
      expect(repository.calls, 0);

      await holdToConfirm(tester, _confirmButton());
      await _finishDelete(tester);

      expect(repository.calls, 1);
      expect(auth.signOuts, 1);
      expect(find.text(_signInScreen), findsOneWidget);
    });

    // REQ-033: João taps "Apagar meu acesso" and does not confirm: the access is kept
    testWidgets('should keep the access when not confirmed', (tester) async {
      await _pumpPage(tester, repository, auth);
      await _tapDelete(tester);

      await tester.tap(inConfirmDialog(find.text(S.back)));
      await tester.pumpAndSettle();

      expect(repository.calls, 0);
      expect(auth.signOuts, 0);
      expect(find.byKey(MyAccessKeys.page), findsOneWidget);
      expect(_isEnabled(tester, MyAccessKeys.delete), isTrue);
    });

    // REQ-033: a single tap on the confirm button is not a confirmation
    testWidgets('should keep the access when the confirm button is only tapped', (tester) async {
      await _pumpPage(tester, repository, auth);
      await _tapDelete(tester);

      await tester.tap(_confirmButton());
      await tester.pumpAndSettle();

      expect(repository.calls, 0);
      expect(confirmDialogFinder, findsOneWidget);
      expect(auth.signOuts, 0);
    });

    // REQ-033: João taps "Sair": he returns to sign in and the access is not deleted
    testWidgets('should sign out without deleting the access', (tester) async {
      await _pumpPage(tester, repository, auth);

      await tester.tap(find.byKey(MyAccessKeys.signOut));
      await tester.pumpAndSettle();

      expect(auth.signOuts, 1);
      expect(repository.calls, 0);
      expect(find.text(_signInScreen), findsOneWidget);
    });

    // REQ-033: tapping twice while deleting asks the database only once
    testWidgets('should delete once when tapped twice', (tester) async {
      repository.held = Completer<Result<MemberAccessDeletionOutcome>>();
      await _pumpPage(tester, repository, auth);
      await _tapDelete(tester);
      await holdToConfirm(tester, _confirmButton());
      await pumpAmbient(tester);

      expect(_label(tester, MyAccessKeys.delete), S.deletingMyAccess);
      expect(_isEnabled(tester, MyAccessKeys.delete), isFalse);
      expect(_isEnabled(tester, MyAccessKeys.signOut), isFalse);

      // The hold button gave way to the spinner: a second hold there must not ask again.
      await holdToConfirm(tester, inConfirmDialog(find.byType(CircularProgressIndicator)));

      expect(confirmDialogFinder, findsOneWidget);
      expect(repository.calls, 1);

      repository.held!.complete(const Result.success(MemberAccessDeletionOutcome.deleted));
      await _finishDelete(tester);

      expect(auth.signOuts, 1);
      expect(find.text(_signInScreen), findsOneWidget);
    });

    // REQ-033: without internet the access is not deleted and João stays signed in
    testWidgets('should stay on the page when deleting fails', (tester) async {
      repository.result = const Result.failure(NetworkFailure());
      await _pumpPage(tester, repository, auth);
      await _tapDelete(tester);

      await holdToConfirm(tester, _confirmButton());
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(auth.signOuts, 0);
      expect(find.byKey(MyAccessKeys.page), findsOneWidget);
      expect(_isEnabled(tester, MyAccessKeys.delete), isTrue);
      expect(_isEnabled(tester, MyAccessKeys.signOut), isTrue);
    });

    // REQ-033: after a failure the dialog stays open, and "Voltar" leaves João signed in
    testWidgets('should keep the dialog open with the error when deleting fails', (tester) async {
      repository.result = const Result.failure(NetworkFailure());
      await _pumpPage(tester, repository, auth);
      await _tapDelete(tester);

      await holdToConfirm(tester, _confirmButton());
      await tester.pumpAndSettle();

      expect(confirmDialogFinder, findsOneWidget);
      expect(repository.calls, 1);

      await tester.tap(inConfirmDialog(find.text(S.back)));
      await tester.pumpAndSettle();

      expect(confirmDialogFinder, findsNothing);
      expect(auth.signOuts, 0);
    });

    // REQ-033: an access already deleted on another device still returns João to sign in
    testWidgets('should sign out when the access was already gone', (tester) async {
      repository.result = const Result.success(MemberAccessDeletionOutcome.noAccess);
      await _pumpPage(tester, repository, auth);
      await _tapDelete(tester);

      await holdToConfirm(tester, _confirmButton());
      await _finishDelete(tester);

      expect(auth.signOuts, 1);
      expect(find.text(_signInScreen), findsOneWidget);
    });

    // REQ-033: "Meu acesso" offers "Apagar meu acesso", "Sair" and the way back
    testWidgets('should show the delete and sign out actions', (tester) async {
      await _pumpPage(tester, repository, auth);

      expect(find.text(S.myAccessTitle), findsOneWidget);
      expect(find.text(S.myAccessHint), findsOneWidget);
      expect(_label(tester, MyAccessKeys.delete), S.deleteMyAccess);
      expect(_label(tester, MyAccessKeys.signOut), S.signOut);
      expect(S.deleteMyAccess, 'Apagar meu acesso');
      expect(S.signOut, 'Sair');
      expect(find.byKey(AppScaffoldKeys.backButton), findsOneWidget);
    });

    // REQ-033: with reduced motion the page is complete right away
    testWidgets('should show the page without motion when reduced', (tester) async {
      await _pumpPage(tester, repository, auth, reduceMotion: true);

      expect(find.text(S.myAccessHint), findsOneWidget);
      expect(find.byKey(MyAccessKeys.delete), findsOneWidget);
      expect(find.byKey(MyAccessKeys.signOut), findsOneWidget);
      expect(tester.hasRunningAnimations, isFalse);
    });
  });
}
