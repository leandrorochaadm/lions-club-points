import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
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
import '../../../../helpers/pump_app.dart';

const _fullName = 'Maria Souza';
const _whatsApp = '(69) 99999-0001';
const _password = 'abcdefgh';

Future<void> _pumpPage(WidgetTester tester, FakeMembershipRequestRepository repository) async {
  await pumpApp(
    tester,
    const MembershipRequestPage(),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        findCityByZipCodeProvider.overrideWithValue(FindCityByZipCode(FakeZipCodeRepository())),
        clubLookupRepositoryProvider.overrideWithValue(FakeClubLookupRepository()),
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

Future<void> _fill(WidgetTester tester) async {
  await _chooseClub(tester);
  await _type(tester, MembershipRequestKeys.fullName, _fullName);
  await _type(tester, MembershipRequestKeys.whatsApp, _whatsApp);
  await _type(tester, MembershipRequestKeys.password, _password);
  await _type(tester, MembershipRequestKeys.passwordConfirmation, _password);
}

Future<void> _send(WidgetTester tester) => tapVisible(tester, SubmitBarKeys.submit);

const _notice =
    'Já existe um associado com este nome no clube. Use outro sobrenome ou fale com a diretoria: talvez ela '
    'já tenha feito o seu cadastro.';

const _duplicate = Result.success(MembershipRequestOutcome.duplicateName);

Finder _nameNotice() => find.descendant(of: find.byKey(MembershipRequestKeys.fullName), matching: find.text(_notice));

String _text(WidgetTester tester, Key field) => tester.widget<EditableText>(_input(field)).controller.text;

void main() {
  group('MembershipRequestPage duplicate name', () {
    // REQ-011: "Maria Souza" active in the Club, a new person asks for "Maria Souza": 0 requests, 1 duplicate name notice
    testWidgets('should show the duplicate name notice under the name field', (tester) async {
      final repository = FakeMembershipRequestRepository()..result = _duplicate;
      await _pumpPage(tester, repository);
      await _fill(tester);
      tester.testTextInput.log.clear();

      await _send(tester);

      expect(repository.calls, hasLength(1));
      expect(S.duplicateMemberName, _notice);
      expect(_nameNotice(), findsOneWidget);
      expect(find.text(_notice), findsOneWidget);
      expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
      expect(find.byType(MembershipRequestPage), findsOneWidget);
      expect(_text(tester, MembershipRequestKeys.fullName), _fullName);
      expect(_text(tester, MembershipRequestKeys.whatsApp), _whatsApp);
      expect(_text(tester, MembershipRequestKeys.password), _password);
      expect(_text(tester, MembershipRequestKeys.passwordConfirmation), _password);
      expect(chosenClubId(tester), 'club-de');
      final resets = tester.testTextInput.log.where((call) => call.method == 'TextInput.finishAutofillContext');
      expect(resets.map((call) => call.arguments), contains(false));
      expect(resets.map((call) => call.arguments), isNot(contains(true)));
    });

    // REQ-011: after the duplicate name notice the person changes the name: the notice goes away and sends again
    testWidgets('should clear the notice when the name changes', (tester) async {
      final repository = FakeMembershipRequestRepository()..result = _duplicate;
      await _pumpPage(tester, repository);
      await _fill(tester);
      await _send(tester);
      expect(_nameNotice(), findsOneWidget);

      await _type(tester, MembershipRequestKeys.fullName, 'Maria Souza Lima');

      expect(find.text(_notice), findsNothing);

      repository.result = const Result.success(MembershipRequestOutcome.submitted);
      await _send(tester);

      expect(repository.calls, hasLength(2));
      expect(repository.calls.last.fullName, 'Maria Souza Lima');
      expect(find.text(_notice), findsNothing);
      expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
    });

    // REQ-011: double tap while the duplicate name answer is pending: 1 call, button busy
    testWidgets('should send once when tapped twice', (tester) async {
      final held = Completer<Result<MembershipRequestOutcome>>();
      final repository = FakeMembershipRequestRepository()..held = held;
      await _pumpPage(tester, repository);
      await _fill(tester);

      await tester.tap(find.byKey(SubmitBarKeys.submit));
      await tester.tap(find.byKey(SubmitBarKeys.submit));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      final button = find.descendant(of: find.byKey(SubmitBarKeys.submit), matching: find.byType(ElevatedButton));
      expect(repository.calls, hasLength(1));
      expect(tester.widget<ElevatedButton>(button).onPressed, isNull);
      expect(find.descendant(of: button, matching: find.byType(CircularProgressIndicator)), findsOneWidget);

      held.complete(_duplicate);
      await tester.pumpAndSettle();

      expect(repository.calls, hasLength(1));
      expect(_nameNotice(), findsOneWidget);
      expect(tester.widget<ElevatedButton>(button).onPressed, isNotNull);
    });
  });
}
