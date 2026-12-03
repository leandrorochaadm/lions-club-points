import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:lions_club_points/features/membership_request/presentation/pages/membership_request_page.dart';

import '../../../../helpers/club_lookup_fakes.dart';

Future<void> _pumpPage(WidgetTester tester, FakeClubLookupRepository repository) =>
    pumpClubLookup(tester, repository, const MembershipRequestPage());

FormState _form(WidgetTester tester) =>
    tester.state<FormState>(find.descendant(of: find.byKey(MembershipRequestKeys.form), matching: find.byType(Form)));

Future<bool> _validate(WidgetTester tester) async {
  final isValid = _form(tester).validate();
  await tester.pumpAndSettle();
  return isValid;
}

Finder _clubWarning() =>
    find.descendant(of: find.byKey(MembershipRequestKeys.clubs), matching: find.text(S.chooseClub));

Finder _cityWarning() =>
    find.descendant(of: find.byKey(MembershipRequestKeys.city), matching: find.text(S.chooseStateAndCity));

void main() {
  group('MembershipRequestPage club of the city', () {
    // REQ-008: João submits without choosing the club: 0 requests, warning "Escolha o seu clube."
    testWidgets('should warn to choose the club when the form is validated without a club', (tester) async {
      await _pumpPage(tester, FakeClubLookupRepository());
      await typeZipCode(tester, joaoHomeZipCode);

      expect(await _validate(tester), isFalse);

      expect(_clubWarning(), findsOneWidget);
      expect(find.text('Escolha o seu clube.'), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(MembershipRequestKeys.city), matching: find.text(S.chooseClub)),
        findsNothing,
      );
    });

    // REQ-008: after the warning, João chooses the Lions Clube de Ji-Paraná: 1 club chosen and the warning goes away
    testWidgets('should clear the club warning when a club is chosen after it', (tester) async {
      await _pumpPage(tester, FakeClubLookupRepository());
      await typeZipCode(tester, joaoHomeZipCode);
      expect(await _validate(tester), isFalse);
      expect(_clubWarning(), findsOneWidget);

      await tapVisible(tester, MembershipRequestKeys.club(clubDe.id));

      expect(find.text(S.chooseClub), findsNothing);
      expect(chosenClubId(tester), 'club-de');
      expect(await _validate(tester), isTrue);
    });

    // REQ-008: João chooses the Lions Clube de Ji-Paraná and submits: 1 club chosen, no warning
    testWidgets('should not warn when city and club are chosen', (tester) async {
      await _pumpPage(tester, FakeClubLookupRepository());
      await typeZipCode(tester, joaoHomeZipCode);
      await tapVisible(tester, MembershipRequestKeys.club(clubDe.id));

      expect(await _validate(tester), isTrue);

      expect(find.text(S.chooseClub), findsNothing);
      expect(find.text(S.chooseStateAndCity), findsNothing);
    });

    // REQ-008: João submits without state and city: only the city is warned, there is no list of clubs
    testWidgets('should only warn about the city when there is no city', (tester) async {
      await _pumpPage(tester, FakeClubLookupRepository());

      expect(await _validate(tester), isFalse);

      expect(_cityWarning(), findsOneWidget);
      expect(find.byKey(MembershipRequestKeys.clubs), findsNothing);
      expect(find.text(S.chooseClub), findsNothing);
    });

    // REQ-008: João submits while the clubs are loading or after they failed to load: no club warning
    testWidgets('should not warn about the club while the clubs are not listed', (tester) async {
      final repository = FakeClubLookupRepository();
      final answer = repository.hold('1100122');
      await _pumpPage(tester, repository);
      await typeZipCodeWithoutSettling(tester, joaoHomeZipCode);
      expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);

      expect(_form(tester).validate(), isTrue);
      await pumpWhileLoading(tester);
      expect(find.text(S.chooseClub), findsNothing);

      answer.complete(const Result<List<CityClub>>.failure(NetworkFailure()));
      await pumpWhileLoading(tester);
      await tester.pumpAndSettle();
      expect(find.text(const NetworkFailure().message), findsOneWidget);

      expect(await _validate(tester), isTrue);
      expect(find.text(S.chooseClub), findsNothing);
    });
  });
}
