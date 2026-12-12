import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:lions_club_points/features/club_lookup/presentation/widgets/club_lookup_section.dart';
import 'package:lions_club_points/features/membership_request/presentation/pages/membership_request_page.dart';
import 'package:tekton_core/tekton_core.dart' show AppSelectableTile;

import '../../../../helpers/club_lookup_fakes.dart';

const _noClubMessage = 'Ainda não há clube desta cidade no aplicativo.';

Future<void> _pumpSection(WidgetTester tester, FakeClubLookupRepository repository) => pumpClubLookup(
  tester,
  repository,
  const Scaffold(body: SingleChildScrollView(child: ClubLookupSection())),
);

FormState _form(WidgetTester tester) =>
    tester.state<FormState>(find.descendant(of: find.byKey(MembershipRequestKeys.form), matching: find.byType(Form)));

void _expectNoClubNotice() {
  expect(find.byKey(MembershipRequestKeys.noClubInCity), findsOneWidget);
  expect(
    find.descendant(of: find.byKey(MembershipRequestKeys.noClubInCity), matching: find.text(S.noClubInCity)),
    findsOneWidget,
  );
  expect(find.text(_noClubMessage), findsOneWidget);
  expect(find.byType(AppSelectableTile), findsNothing);
}

void _expectNoNotice() {
  expect(find.byKey(MembershipRequestKeys.noClubInCity), findsNothing);
  expect(find.text(S.noClubInCity), findsNothing);
}

void _expectBothClubs() {
  expect(find.byKey(MembershipRequestKeys.club(clubDe.id)), findsOneWidget);
  expect(find.byKey(MembershipRequestKeys.club(clubCentro.id)), findsOneWidget);
  expect(find.byType(AppSelectableTile), findsNWidgets(2));
}

void main() {
  group('ClubLookupSection city without club', () {
    // REQ-009: Ana chooses "Rondônia" and "Presidente Médici", with no club in the app: 0 clubs, city without club
    // notice
    testWidgets('should warn that the city has no club when the city has no clubs', (tester) async {
      final repository = FakeClubLookupRepository();
      await _pumpSection(tester, repository);

      await typeZipCode(tester, presidenteMediciZipCode);

      expect(repository.calls, ['1100254']);
      _expectNoClubNotice();
    });

    // REQ-009: Ji-Paraná has 2 clubs in the app: 2 options, no city without club notice
    testWidgets('should not warn about a city without club when the city has clubs', (tester) async {
      await _pumpSection(tester, FakeClubLookupRepository());

      await typeZipCode(tester, joaoHomeZipCode);

      _expectBothClubs();
      _expectNoNotice();
    });

    // REQ-009: with the zip code empty there is no chosen city yet: no lookup, no notice
    testWidgets('should not warn about a city without club before the city is found', (tester) async {
      final repository = FakeClubLookupRepository();

      await _pumpSection(tester, repository);

      expect(repository.calls, isEmpty);
      _expectNoNotice();
    });

    // REQ-009: while the clubs of Presidente Médici are loading there is no notice; it shows once they come back empty
    testWidgets('should warn only after the clubs finish loading empty', (tester) async {
      final repository = FakeClubLookupRepository();
      final answer = repository.hold('1100254');
      await _pumpSection(tester, repository);

      await typeZipCodeWithoutSettling(tester, presidenteMediciZipCode);

      expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);
      _expectNoNotice();

      answer.complete(const Result<List<CityClub>>.success([]));
      await pumpWhileLoading(tester);
      await tester.pumpAndSettle();

      expect(find.byKey(AsyncViewKeys.loading), findsNothing);
      _expectNoClubNotice();
    });

    // REQ-009: the clubs of Presidente Médici fail to load: error with try again, no city without club notice
    testWidgets('should not warn about a city without club when the clubs fail to load', (tester) async {
      final repository = FakeClubLookupRepository()..failure = const NetworkFailure();
      await _pumpSection(tester, repository);

      await typeZipCode(tester, presidenteMediciZipCode);

      expect(repository.calls, ['1100254']);
      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(find.byKey(StateViewsKeys.retry), findsOneWidget);
      _expectNoNotice();
    });

    // REQ-009: Ana changes the zip code from Presidente Médici to Ji-Paraná: the notice goes away, 2 clubs
    testWidgets('should hide the notice when the zip code changes to a city with clubs', (tester) async {
      final repository = FakeClubLookupRepository();
      await _pumpSection(tester, repository);
      await typeZipCode(tester, presidenteMediciZipCode);
      _expectNoClubNotice();

      await typeZipCode(tester, joaoHomeZipCode);

      expect(repository.calls, ['1100254', '1100122']);
      _expectNoNotice();
      _expectBothClubs();
    });

    // REQ-009: Ana submits with Presidente Médici, with no club in the app: city without club notice and "Escolha o seu
    // clube."
    testWidgets(
      'should warn to choose the club together with the city without club notice when the form is validated',
      (
        tester,
      ) async {
        await pumpClubLookup(tester, FakeClubLookupRepository(), const MembershipRequestPage());
        await typeZipCode(tester, presidenteMediciZipCode);

        final isValid = _form(tester).validate();
        await tester.pumpAndSettle();

        expect(isValid, isFalse);
        _expectNoClubNotice();
        expect(
          find.descendant(of: find.byKey(MembershipRequestKeys.clubs), matching: find.text(S.chooseClub)),
          findsOneWidget,
        );
        expect(find.text('Escolha o seu clube.'), findsOneWidget);
      },
    );
  });
}
