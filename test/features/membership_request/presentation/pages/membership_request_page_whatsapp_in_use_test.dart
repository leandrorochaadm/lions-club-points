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

const _notice = 'Este WhatsApp já está em uso. Use outro número ou fale com a diretoria.';

const _inUse = Result.success(MembershipRequestOutcome.whatsAppInUse);

Finder _whatsAppNotice() =>
    find.descendant(of: find.byKey(MembershipRequestKeys.whatsApp), matching: find.text(_notice));

String _text(WidgetTester tester, Key field) => tester.widget<EditableText>(_input(field)).controller.text;

void main() {
  group('MembershipRequestPage WhatsApp in use', () {
    // REQ-012: Maria asks to sign up with (69) 99999-0001, which belongs to João's access: 0 requests, 1 number in use notice
    testWidgets('should show the WhatsApp in use notice under the WhatsApp field', (tester) async {
      final repository = FakeMembershipRequestRepository()..result = _inUse;
      await _pumpPage(tester, repository);
      await _fill(tester);
      final typedWhatsApp = _text(tester, MembershipRequestKeys.whatsApp);
      tester.testTextInput.log.clear();

      await _send(tester);

      expect(repository.calls, hasLength(1));
      expect(S.whatsAppInUse, _notice);
      expect(_whatsAppNotice(), findsOneWidget);
      expect(find.text(_notice), findsOneWidget);
      expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
      expect(find.byType(MembershipRequestPage), findsOneWidget);
      expect(_text(tester, MembershipRequestKeys.fullName), _fullName);
      expect(_text(tester, MembershipRequestKeys.whatsApp), typedWhatsApp);
      expect(_text(tester, MembershipRequestKeys.password), _password);
      expect(_text(tester, MembershipRequestKeys.passwordConfirmation), _password);
      expect(chosenClubId(tester), 'club-de');
      final resets = tester.testTextInput.log.where((call) => call.method == 'TextInput.finishAutofillContext');
      expect(resets.map((call) => call.arguments), contains(false));
      expect(resets.map((call) => call.arguments), isNot(contains(true)));
    });

    // REQ-012: Maria then asks to sign up with (69) 99999-0005, her son's, which is not in use: 1 request sent
    testWidgets('should clear the notice when the WhatsApp changes', (tester) async {
      final repository = FakeMembershipRequestRepository()..result = _inUse;
      await _pumpPage(tester, repository);
      await _fill(tester);
      await _send(tester);
      expect(_whatsAppNotice(), findsOneWidget);

      await _type(tester, MembershipRequestKeys.whatsApp, '(69) 99999-0005');

      expect(find.text(_notice), findsNothing);

      repository.result = const Result.success(MembershipRequestOutcome.submitted);
      await _send(tester);

      expect(repository.calls, hasLength(2));
      expect(repository.calls.last.whatsApp, '69999990005');
      expect(find.text(_notice), findsNothing);
      expect(find.byKey(SubmitBarKeys.errorBanner), findsNothing);
    });

    // REQ-012: double tap while the number in use answer is pending: 1 call, button busy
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

      held.complete(_inUse);
      await tester.pumpAndSettle();

      expect(repository.calls, hasLength(1));
      expect(_whatsAppNotice(), findsOneWidget);
      expect(tester.widget<ElevatedButton>(button).onPressed, isNotNull);
    });

    // REQ-012: after the duplicate name notice the new send finds the number in use: only the number notice stays
    testWidgets('should replace the name notice with the WhatsApp notice', (tester) async {
      final repository = FakeMembershipRequestRepository()
        ..result = const Result.success(MembershipRequestOutcome.duplicateName);
      await _pumpPage(tester, repository);
      await _fill(tester);
      await _send(tester);
      expect(find.text(S.duplicateMemberName), findsOneWidget);

      repository.result = _inUse;
      await _send(tester);

      expect(repository.calls, hasLength(2));
      expect(find.text(S.duplicateMemberName), findsNothing);
      expect(_whatsAppNotice(), findsOneWidget);
    });
  });
}
