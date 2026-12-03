import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/submit_bar.dart';
import 'package:lions_club_points/features/club_lookup/presentation/providers/club_lookup_providers.dart';
import 'package:lions_club_points/features/location/domain/usecases/find_city_by_zip_code.dart';
import 'package:lions_club_points/features/location/presentation/providers/location_providers.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/submit_membership_request.dart';
import 'package:lions_club_points/features/membership_request/presentation/pages/membership_request_page.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_request_providers.dart';

import '../../../../helpers/club_lookup_fakes.dart';
import '../../../../helpers/membership_request_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _fullName = 'João Silva';
const _whatsApp = '(69) 99999-0001';
const _password = 'abcdefgh';

Future<void> _pumpPage(
  WidgetTester tester,
  FakeMembershipRequestRepository repository, {
  FakeClubLookupRepository? clubRepository,
}) async {
  await pumpApp(
    tester,
    const MembershipRequestPage(),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        findCityByZipCodeProvider.overrideWithValue(FindCityByZipCode(FakeZipCodeRepository())),
        clubLookupRepositoryProvider.overrideWithValue(clubRepository ?? FakeClubLookupRepository()),
        submitMembershipRequestProvider.overrideWithValue(SubmitMembershipRequest(repository)),
      ],
    ),
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> _chooseClub(WidgetTester tester) async {
  await typeZipCode(tester, joaoHomeZipCode);
  await tapVisible(tester, MembershipRequestKeys.club(clubDe.id));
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
  String fullName = _fullName,
  String whatsApp = _whatsApp,
  String password = _password,
  String? passwordConfirmation,
}) async {
  await _type(tester, MembershipRequestKeys.fullName, fullName);
  await _type(tester, MembershipRequestKeys.whatsApp, whatsApp);
  await _type(tester, MembershipRequestKeys.password, password);
  await _type(tester, MembershipRequestKeys.passwordConfirmation, passwordConfirmation ?? password);
}

Future<void> _send(WidgetTester tester) => tapVisible(tester, SubmitBarKeys.submit);

Finder _warning(Key field, String message) => find.descendant(of: find.byKey(field), matching: find.text(message));

String _text(WidgetTester tester, Key field) => tester.widget<EditableText>(_input(field)).controller.text;

bool _isObscured(WidgetTester tester, Key field) => tester.widget<EditableText>(_input(field)).obscureText;

/// What each `finishAutofillContext` call asked for (`false` = do not save).
List<Object?> _autofillResets(WidgetTester tester) => tester.testTextInput.log
    .where((call) => call.method == 'TextInput.finishAutofillContext')
    .map((call) => call.arguments)
    .toList();

void _expectFieldsKept(WidgetTester tester) {
  expect(_text(tester, MembershipRequestKeys.fullName), _fullName);
  expect(_text(tester, MembershipRequestKeys.whatsApp), _whatsApp);
  expect(_text(tester, MembershipRequestKeys.password), _password);
  expect(_text(tester, MembershipRequestKeys.passwordConfirmation), _password);
  expect(chosenClubId(tester), 'club-de');
}

void _expectNoWarningNorBanner() {
  expect(find.text(S.memberPasswordTooShort), findsNothing);
  expect(find.text(S.memberPasswordsDoNotMatch), findsNothing);
  expect(find.text(S.needsFullName), findsNothing);
  expect(find.text(S.requiredField), findsNothing);
  expect(find.text(S.invalidWhatsApp), findsNothing);
  expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
}

void main() {
  group('MembershipRequestPage form', () {
    // REQ-010: "João Silva", (69) 99999-0001, password "abcdefg" with 7 characters: 0 requests, short password warning
    testWidgets('should warn short password and send nothing when the password has 7 characters', (tester) async {
      final repository = FakeMembershipRequestRepository();
      await _pumpPage(tester, repository);
      await _chooseClub(tester);
      await _fill(tester, password: 'abcdefg');

      await _send(tester);

      expect(repository.calls, isEmpty);
      expect(_warning(MembershipRequestKeys.password, S.memberPasswordTooShort), findsOneWidget);
      expect(find.text('A senha precisa ter pelo menos 8 caracteres.'), findsOneWidget);
      expect(find.text(S.memberPasswordsDoNotMatch), findsNothing);
    });

    // REQ-010: "João Silva", (69) 99999-0001, password "abcdefgh" with 8 characters, repeated: 1 request sent
    testWidgets('should send one request with the chosen club when the password has 8 characters', (tester) async {
      final repository = FakeMembershipRequestRepository();
      await _pumpPage(tester, repository);
      await _chooseClub(tester);
      await _fill(tester);

      await _send(tester);

      expect(repository.calls, [
        (clubId: 'club-de', fullName: 'João Silva', whatsApp: '69999990001', password: 'abcdefgh'),
      ]);
      _expectNoWarningNorBanner();
    });

    // REQ-010: "João Silva", (69) 99999-0001, password "abcdefghi" with 9 characters, repeated: 1 request sent
    testWidgets('should send one request when the password has 9 characters', (tester) async {
      final repository = FakeMembershipRequestRepository();
      await _pumpPage(tester, repository);
      await _chooseClub(tester);
      await _fill(tester, password: 'abcdefghi');

      await _send(tester);

      expect(repository.calls, hasLength(1));
      expect(repository.calls.single.password, 'abcdefghi');
      _expectNoWarningNorBanner();
    });

    // REQ-010: password "12345678" with 8 characters, only digits: 1 request sent
    testWidgets('should send one request when the password has only digits', (tester) async {
      final repository = FakeMembershipRequestRepository();
      await _pumpPage(tester, repository);
      await _chooseClub(tester);
      await _fill(tester, password: '12345678');

      await _send(tester);

      expect(repository.calls, hasLength(1));
      expect(repository.calls.single.password, '12345678');
      _expectNoWarningNorBanner();
    });

    // REQ-010: password "abcdefgh" and repeated password "abcdefgx": 0 requests, warning "As senhas não são iguais."
    testWidgets('should warn mismatch and send nothing when the passwords differ', (tester) async {
      final repository = FakeMembershipRequestRepository();
      await _pumpPage(tester, repository);
      await _chooseClub(tester);
      await _fill(tester, passwordConfirmation: 'abcdefgx');

      await _send(tester);

      expect(repository.calls, isEmpty);
      expect(_warning(MembershipRequestKeys.passwordConfirmation, S.memberPasswordsDoNotMatch), findsOneWidget);
      expect(find.text('As senhas não são iguais.'), findsOneWidget);
      expect(find.text(S.memberPasswordTooShort), findsNothing);
    });

    // REQ-010: name "João" without last name: 0 requests, 1 warning asking for first and last name
    testWidgets('should warn full name and send nothing when the last name is missing', (tester) async {
      final repository = FakeMembershipRequestRepository();
      await _pumpPage(tester, repository);
      await _chooseClub(tester);
      await _fill(tester, fullName: 'João');

      await _send(tester);

      expect(repository.calls, isEmpty);
      expect(_warning(MembershipRequestKeys.fullName, S.needsFullName), findsOneWidget);
      expect(find.text(S.needsFullName), findsOneWidget);
    });

    // REQ-010: empty name: 0 requests, required field warning on the name
    testWidgets('should require the name', (tester) async {
      final repository = FakeMembershipRequestRepository();
      await _pumpPage(tester, repository);
      await _chooseClub(tester);
      await _fill(tester, fullName: '');

      await _send(tester);

      expect(repository.calls, isEmpty);
      expect(_warning(MembershipRequestKeys.fullName, S.requiredField), findsOneWidget);
    });

    // REQ-010: WhatsApp "99999-0001" without area code: 0 requests, invalid WhatsApp warning
    testWidgets('should warn and send nothing when the WhatsApp has no area code', (tester) async {
      final repository = FakeMembershipRequestRepository();
      await _pumpPage(tester, repository);
      await _chooseClub(tester);
      await _fill(tester, whatsApp: '99999-0001');

      await _send(tester);

      expect(repository.calls, isEmpty);
      expect(_warning(MembershipRequestKeys.whatsApp, S.invalidWhatsApp), findsOneWidget);
    });

    // REQ-010: right fields without city nor club: 0 requests, warning on the city
    testWidgets('should send nothing without city and club', (tester) async {
      final repository = FakeMembershipRequestRepository();
      await _pumpPage(tester, repository);
      await _fill(tester);

      await _send(tester);

      expect(repository.calls, isEmpty);
      expect(_warning(MembershipRequestKeys.city, S.chooseStateAndCity), findsOneWidget);
    });

    // REQ-010: everything empty: 0 requests, warnings on city, name, WhatsApp and password at once
    testWidgets('should show every warning at once', (tester) async {
      final repository = FakeMembershipRequestRepository();
      await _pumpPage(tester, repository);

      await _send(tester);

      expect(repository.calls, isEmpty);
      expect(_warning(MembershipRequestKeys.city, S.chooseStateAndCity), findsOneWidget);
      expect(_warning(MembershipRequestKeys.fullName, S.requiredField), findsOneWidget);
      expect(_warning(MembershipRequestKeys.whatsApp, S.requiredField), findsOneWidget);
      expect(_warning(MembershipRequestKeys.password, S.memberPasswordTooShort), findsOneWidget);
    });

    // REQ-010: city chosen, list of clubs failed, right fields: 0 requests, the list error stays
    testWidgets('should send nothing while no club is chosen', (tester) async {
      final repository = FakeMembershipRequestRepository();
      final clubRepository = FakeClubLookupRepository()..failure = const NetworkFailure();
      await _pumpPage(tester, repository, clubRepository: clubRepository);
      await typeZipCode(tester, joaoHomeZipCode);
      await _fill(tester);

      await _send(tester);

      expect(repository.calls, isEmpty);
      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
    });

    // REQ-010: no internet when sending: 1 call, banner, fields kept and autofill reset without saving
    testWidgets('should show the failure banner and keep the fields when sending fails', (tester) async {
      final repository = FakeMembershipRequestRepository()..result = const Result.failure(NetworkFailure());
      await _pumpPage(tester, repository);
      await _chooseClub(tester);
      await _fill(tester);
      tester.testTextInput.log.clear();

      await _send(tester);

      expect(repository.calls, hasLength(1));
      expect(
        find.descendant(of: find.byKey(SubmitBarKeys.errorBanner), matching: find.text(const NetworkFailure().message)),
        findsOneWidget,
      );
      _expectFieldsKept(tester);
      expect(_autofillResets(tester), contains(false));
      expect(_autofillResets(tester), isNot(contains(true)));
    });

    // REQ-010: unexpected error when sending: 1 call, unexpected failure banner
    testWidgets('should show the unexpected failure banner', (tester) async {
      final repository = FakeMembershipRequestRepository()..result = const Result.failure(UnexpectedFailure());
      await _pumpPage(tester, repository);
      await _chooseClub(tester);
      await _fill(tester);

      await _send(tester);

      expect(repository.calls, hasLength(1));
      expect(
        find.descendant(
          of: find.byKey(SubmitBarKeys.errorBanner),
          matching: find.text(const UnexpectedFailure().message),
        ),
        findsOneWidget,
      );
    });

    // REQ-010: double tap while the request is being sent: 1 call, button disabled and spinning until it ends
    testWidgets('should send once when the button is tapped twice', (tester) async {
      final held = Completer<Result<MembershipRequestOutcome>>();
      final repository = FakeMembershipRequestRepository()..held = held;
      await _pumpPage(tester, repository);
      await _chooseClub(tester);
      await _fill(tester);

      await tester.tap(find.byKey(SubmitBarKeys.submit));
      await tester.tap(find.byKey(SubmitBarKeys.submit));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      final button = find.descendant(of: find.byKey(SubmitBarKeys.submit), matching: find.byType(ElevatedButton));
      expect(repository.calls, hasLength(1));
      expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
      expect(find.descendant(of: button, matching: find.byType(CircularProgressIndicator)), findsOneWidget);

      held.complete(const Result.success(MembershipRequestOutcome.submitted));
      await tester.pumpAndSettle();

      expect(repository.calls, hasLength(1));
      expect(find.descendant(of: button, matching: find.byType(CircularProgressIndicator)), findsNothing);
      expect(tester.widget<ElevatedButton>(button).onPressed, isNotNull);
    });

    // REQ-010: request sent: no error, no banner, fields kept and the screen stays
    testWidgets('should keep the screen without a banner after sending', (tester) async {
      final repository = FakeMembershipRequestRepository();
      await _pumpPage(tester, repository);
      await _chooseClub(tester);
      await _fill(tester);

      await _send(tester);

      final submitBar = tester.widget<SubmitBar>(find.byKey(MembershipRequestKeys.submitBar));
      expect(submitBar.state.hasError, isFalse);
      expect(submitBar.state.isLoading, isFalse);
      expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
      expect(find.byType(MembershipRequestPage), findsOneWidget);
      _expectFieldsKept(tester);
    });

    // REQ-010: tapping the eye of the password and of the repeated password: autofill reset each time, text toggles
    testWidgets('should reset autofill when each eye is tapped', (tester) async {
      await _pumpPage(tester, FakeMembershipRequestRepository());
      await _fill(tester);
      tester.testTextInput.log.clear();
      expect(_isObscured(tester, MembershipRequestKeys.password), isTrue);
      expect(_isObscured(tester, MembershipRequestKeys.passwordConfirmation), isTrue);

      await tapVisible(tester, MembershipRequestKeys.togglePassword);
      expect(_isObscured(tester, MembershipRequestKeys.password), isFalse);
      expect(_autofillResets(tester), [false]);

      await tapVisible(tester, MembershipRequestKeys.togglePassword);
      expect(_isObscured(tester, MembershipRequestKeys.password), isTrue);
      expect(_autofillResets(tester), [false, false]);

      await tapVisible(tester, MembershipRequestKeys.togglePasswordConfirmation);
      expect(_isObscured(tester, MembershipRequestKeys.passwordConfirmation), isFalse);
      expect(_autofillResets(tester), [false, false, false]);

      await tapVisible(tester, MembershipRequestKeys.togglePasswordConfirmation);
      expect(_isObscured(tester, MembershipRequestKeys.passwordConfirmation), isTrue);
      expect(_autofillResets(tester), [false, false, false, false]);
    });
  });
}
