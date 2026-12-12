import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:lions_club_points/features/club_lookup/presentation/widgets/club_lookup_section.dart';
import 'package:tekton_core/tekton_core.dart' show AppSelectableTile;

import '../../../../helpers/club_lookup_fakes.dart';

/// Mounts the section alone, to observe the club it hands to the page.
Future<void> _pumpSection(WidgetTester tester, FakeClubLookupRepository repository, [List<CityClub?>? received]) =>
    pumpClubLookup(
      tester,
      repository,
      Scaffold(
        body: SingleChildScrollView(child: ClubLookupSection(onClubChanged: received?.add)),
      ),
    );

Finder _clubOption(CityClub club) => find.byKey(MembershipRequestKeys.club(club.id));

void _expectBothClubs() {
  expect(_clubOption(clubDe), findsOneWidget);
  expect(_clubOption(clubCentro), findsOneWidget);
  expect(find.byType(AppSelectableTile), findsNWidgets(2));
}

void main() {
  group('ClubLookupSection clubs of the city', () {
    // REQ-008: Ji-Paraná with the clubs "Lions Clube Ji-Paraná Centro" and "Lions Clube de Ji-Paraná": 2 clubs,
    // "Lions Clube de Ji-Paraná" first
    testWidgets('should list the city clubs in alphabetical order when the city is found', (tester) async {
      final repository = FakeClubLookupRepository();
      await _pumpSection(tester, repository);

      await typeZipCode(tester, joaoHomeZipCode);

      expect(repository.calls, ['1100122']);
      _expectBothClubs();
      expect(find.text('Lions Clube de Ji-Paraná'), findsOneWidget);
      expect(find.text('Lions Clube Ji-Paraná Centro'), findsOneWidget);
      expect(
        tester.getTopLeft(_clubOption(clubDe)).dy,
        lessThan(tester.getTopLeft(_clubOption(clubCentro)).dy),
      );
      expect(chosenClubId(tester), isNull);
    });

    // REQ-008: João chooses the Lions Clube de Ji-Paraná: 1 club chosen
    testWidgets('should hand the chosen club to the page when a club is chosen', (tester) async {
      final received = <CityClub?>[];
      await _pumpSection(tester, FakeClubLookupRepository(), received);
      await typeZipCode(tester, joaoHomeZipCode);

      await tapVisible(tester, MembershipRequestKeys.club(clubDe.id));

      expect(received, const [CityClub(id: 'club-de', name: 'Lions Clube de Ji-Paraná')]);
      expect(chosenClubId(tester), 'club-de');
    });

    // REQ-008: João chooses one club and then the other: a single club stays chosen
    testWidgets('should keep a single club chosen when another club is chosen', (tester) async {
      final received = <CityClub?>[];
      await _pumpSection(tester, FakeClubLookupRepository(), received);
      await typeZipCode(tester, joaoHomeZipCode);
      await tapVisible(tester, MembershipRequestKeys.club(clubDe.id));

      await tapVisible(tester, MembershipRequestKeys.club(clubCentro.id));

      expect(received, const [clubDe, clubCentro]);
      expect(chosenClubId(tester), 'club-centro');
    });

    // REQ-008: changing the city clears the chosen club: the new city starts without a club
    testWidgets('should clear the chosen club when the zip code changes', (tester) async {
      final received = <CityClub?>[];
      await _pumpSection(tester, FakeClubLookupRepository(), received);
      await typeZipCode(tester, joaoHomeZipCode);
      await tapVisible(tester, MembershipRequestKeys.club(clubDe.id));

      await typeZipCode(tester, pedroClubZipCode);

      expect(received, const [clubDe, null]);
      _expectBothClubs();
      expect(chosenClubId(tester), isNull);
    });

    // REQ-008: without state and city chosen, no club is looked up nor shown
    testWidgets('should not look up clubs before the city is found', (tester) async {
      final repository = FakeClubLookupRepository();

      await _pumpSection(tester, repository);

      expect(repository.calls, isEmpty);
      expect(find.byKey(MembershipRequestKeys.clubs), findsNothing);
      expect(find.byType(AppSelectableTile), findsNothing);
      expect(find.byKey(AsyncViewKeys.loading), findsNothing);
    });

    // REQ-008: while the clubs of Ji-Paraná are being looked up, the section shows that it is loading
    testWidgets('should show loading while the clubs are being looked up', (tester) async {
      final repository = FakeClubLookupRepository();
      final answer = repository.hold('1100122');
      await _pumpSection(tester, repository);

      await typeZipCodeWithoutSettling(tester, joaoHomeZipCode);

      expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);
      expect(find.byType(AppSelectableTile), findsNothing);

      answer.complete(const Result<List<CityClub>>.success([clubDe, clubCentro]));
      await pumpWhileLoading(tester);
      await tester.pumpAndSettle();

      expect(find.byKey(AsyncViewKeys.loading), findsNothing);
      _expectBothClubs();
    });

    // REQ-008: without internet the clubs cannot be shown: error message with "Tentar de novo"
    testWidgets('should show the error with try again when the clubs fail to load', (tester) async {
      final repository = FakeClubLookupRepository()..failure = const NetworkFailure();
      await _pumpSection(tester, repository);

      await typeZipCode(tester, joaoHomeZipCode);

      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(find.byKey(StateViewsKeys.retry), findsOneWidget);
      expect(find.text(S.tryAgain), findsOneWidget);
      expect(find.byType(AppSelectableTile), findsNothing);
    });

    // REQ-008: after the error, trying again shows the 2 clubs of Ji-Paraná
    testWidgets('should list the clubs after trying again', (tester) async {
      final repository = FakeClubLookupRepository()..failure = const NetworkFailure();
      await _pumpSection(tester, repository);
      await typeZipCode(tester, joaoHomeZipCode);
      repository.failure = null;

      await tapVisible(tester, StateViewsKeys.retry);

      expect(repository.calls, ['1100122', '1100122']);
      expect(find.text(const NetworkFailure().message), findsNothing);
      _expectBothClubs();
    });
  });
}
