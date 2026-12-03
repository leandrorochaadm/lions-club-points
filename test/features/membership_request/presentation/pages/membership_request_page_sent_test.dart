import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club_lookup/presentation/providers/club_lookup_providers.dart';
import 'package:lions_club_points/features/location/domain/usecases/find_city_by_zip_code.dart';
import 'package:lions_club_points/features/location/presentation/providers/location_providers.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/submit_membership_request.dart';
import 'package:lions_club_points/features/membership_request/presentation/pages/membership_request_page.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_request_providers.dart';

import '../../../../helpers/club_lookup_fakes.dart';
import '../../../../helpers/membership_request_fakes.dart';

const _sentMessage = 'Cadastro enviado. Agora é só esperar a diretoria do seu clube aprovar.';
const _signInScreen = 'destino: /';

/// Mounts the page on its own route, so that `Routes.home` stands for the sign in screen.
Future<void> _pumpPage(WidgetTester tester, FakeMembershipRequestRepository repository) async {
  tester.view.physicalSize = const Size(360, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      findCityByZipCodeProvider.overrideWithValue(FindCityByZipCode(FakeZipCodeRepository())),
      clubLookupRepositoryProvider.overrideWithValue(FakeClubLookupRepository()),
      submitMembershipRequestProvider.overrideWithValue(SubmitMembershipRequest(repository)),
    ],
  );
  addTearDown(container.dispose);

  final router = GoRouter(
    initialLocation: Routes.membershipRequest,
    routes: [
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const Scaffold(body: Text(_signInScreen)),
      ),
      GoRoute(path: Routes.membershipRequest, builder: (context, state) => const MembershipRequestPage()),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(
        theme: AppTheme.light(),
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
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, Key field, String text) async {
  await tester.ensureVisible(find.byKey(field));
  await tester.pumpAndSettle();
  await tester.enterText(find.descendant(of: find.byKey(field), matching: find.byType(EditableText)), text);
  await tester.pumpAndSettle();
}

Future<void> _fillDetails(WidgetTester tester) async {
  await _type(tester, MembershipRequestKeys.fullName, 'João Silva');
  await _type(tester, MembershipRequestKeys.whatsApp, '(69) 99999-0001');
  await _type(tester, MembershipRequestKeys.password, 'abcdefgh');
  await _type(tester, MembershipRequestKeys.passwordConfirmation, 'abcdefgh');
}

/// Chooses "Lions Clube de Ji-Paraná" and fills the four fields.
Future<void> _fillRequest(WidgetTester tester) async {
  await typeZipCode(tester, joaoHomeZipCode);
  await tapVisible(tester, MembershipRequestKeys.club(clubDe.id));
  await _fillDetails(tester);
}

Future<void> _send(WidgetTester tester) => tapVisible(tester, SubmitBarKeys.submit);

void _expectStayedWithoutSentMessage() {
  expect(find.text(S.membershipRequestSent), findsNothing);
  expect(find.byType(MembershipRequestPage), findsOneWidget);
  expect(find.text(_signInScreen), findsNothing);
}

void main() {
  group('MembershipRequestPage sent', () {
    // REQ-013: João sends the request in "Lions Clube de Ji-Paraná": 1 waiting request, 0 sign ins allowed
    testWidgets('should show the sent message and go back to sign in when the request is sent', (tester) async {
      final repository = FakeMembershipRequestRepository();
      await _pumpPage(tester, repository);
      await _fillRequest(tester);

      await _send(tester);

      expect(repository.calls, [
        (clubId: 'club-de', fullName: 'João Silva', whatsApp: '69999990001', password: 'abcdefgh'),
      ]);
      expect(S.membershipRequestSent, _sentMessage);
      expect(find.text(S.membershipRequestSent), findsOneWidget);
      expect(find.text(_signInScreen), findsOneWidget);
      expect(find.byType(MembershipRequestPage), findsNothing);
    });

    testWidgets('should not show the sent message nor leave when the name is refused', (tester) async {
      final repository = FakeMembershipRequestRepository()
        ..result = const Result.success(MembershipRequestOutcome.duplicateName);
      await _pumpPage(tester, repository);
      await _fillRequest(tester);

      await _send(tester);

      expect(repository.calls, hasLength(1));
      expect(find.text(S.duplicateMemberName), findsOneWidget);
      _expectStayedWithoutSentMessage();
    });

    testWidgets('should not show the sent message nor leave when sending fails', (tester) async {
      final repository = FakeMembershipRequestRepository()..result = const Result.failure(NetworkFailure());
      await _pumpPage(tester, repository);
      await _fillRequest(tester);

      await _send(tester);

      expect(repository.calls, hasLength(1));
      expect(
        find.descendant(of: find.byKey(SubmitBarKeys.errorBanner), matching: find.text(const NetworkFailure().message)),
        findsOneWidget,
      );
      _expectStayedWithoutSentMessage();
    });

    testWidgets('should send once and show one message when tapped twice', (tester) async {
      final held = Completer<Result<MembershipRequestOutcome>>();
      final repository = FakeMembershipRequestRepository()..held = held;
      await _pumpPage(tester, repository);
      await _fillRequest(tester);

      await tester.tap(find.byKey(SubmitBarKeys.submit));
      await tester.tap(find.byKey(SubmitBarKeys.submit));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(repository.calls, hasLength(1));

      held.complete(const Result.success(MembershipRequestOutcome.submitted));
      await tester.pumpAndSettle();

      expect(repository.calls, hasLength(1));
      expect(find.text(S.membershipRequestSent), findsOneWidget);
      expect(find.text(_signInScreen), findsOneWidget);
    });

    testWidgets('should not leave when the form is invalid', (tester) async {
      final repository = FakeMembershipRequestRepository();
      await _pumpPage(tester, repository);
      await _fillDetails(tester);

      await _send(tester);

      expect(repository.calls, isEmpty);
      expect(find.text(S.chooseStateAndCity), findsOneWidget);
      _expectStayedWithoutSentMessage();
    });
  });
}
