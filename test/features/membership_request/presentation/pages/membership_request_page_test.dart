import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';
import 'package:lions_club_points/features/location/domain/entities/zip_code.dart';
import 'package:lions_club_points/features/location/domain/repositories/zip_code_repository.dart';
import 'package:lions_club_points/features/location/domain/usecases/find_city_by_zip_code.dart';
import 'package:lions_club_points/features/location/presentation/providers/location_providers.dart';
import 'package:lions_club_points/features/membership_request/presentation/pages/membership_request_page.dart';

import '../../../../helpers/pump_app.dart';

const _jiParana = City(ibgeCode: '1100122', name: 'Ji-Paraná', stateCode: 'RO');

const _joaoHomeZipCode = '76900000';
const _incompleteZipCode = '7690000';

class _FakeZipCodeRepository implements ZipCodeRepository {
  _FakeZipCodeRepository([this.cities = const {_joaoHomeZipCode: _jiParana}]);

  final Map<String, City> cities;

  /// Zip codes whose answer is held until the test completes it.
  final Map<String, Completer<Result<City>>> pending = {};

  final List<ZipCode> calls = [];

  Completer<Result<City>> hold(String digits) => pending[digits] = Completer<Result<City>>();

  @override
  Future<Result<City>> findCity(ZipCode zipCode) {
    calls.add(zipCode);
    final held = pending[zipCode.digits];
    if (held != null) return held.future;
    final city = cities[zipCode.digits];
    return Future.value(city == null ? const Result<City>.failure(ZipCodeNotFound()) : Result<City>.success(city));
  }
}

Future<void> _pumpPage(WidgetTester tester, _FakeZipCodeRepository repository) async {
  await pumpApp(
    tester,
    const MembershipRequestPage(),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [findCityByZipCodeProvider.overrideWithValue(FindCityByZipCode(repository))],
    ),
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

/// Advances time without settling: the progress indicator never stops while searching.
Future<void> _pumpWhileSearching(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
}

Future<void> _typeZipCode(WidgetTester tester, String text) async {
  await tester.enterText(_editableIn(MembershipRequestKeys.zipCode), text);
  await tester.pumpAndSettle();
}

FormState _form(WidgetTester tester) =>
    tester.state<FormState>(find.descendant(of: find.byKey(MembershipRequestKeys.form), matching: find.byType(Form)));

Future<bool> _validate(WidgetTester tester) async {
  final isValid = _form(tester).validate();
  await tester.pumpAndSettle();
  return isValid;
}

Finder _editableIn(Key key) => find.descendant(of: find.byKey(key), matching: find.byType(EditableText));

String _textOf(WidgetTester tester, Key key) => tester.widget<EditableText>(_editableIn(key)).controller.text;

Finder _cityWarning() =>
    find.descendant(of: find.byKey(MembershipRequestKeys.city), matching: find.text(S.chooseStateAndCity));

void main() {
  group('MembershipRequestPage club choice', () {
    // REQ-006: João submits without choosing the city: 0 requests, warning "Escolha o estado e a cidade."
    testWidgets('should warn to choose state and city when the form is validated without a city', (tester) async {
      await _pumpPage(tester, _FakeZipCodeRepository());

      expect(await _validate(tester), isFalse);

      expect(_cityWarning(), findsOneWidget);
      expect(find.text('Escolha o estado e a cidade.'), findsOneWidget);
    });

    // REQ-006: João informs the zip code 76900000 of Ji-Paraná and submits: city chosen, no warning
    testWidgets('should not warn when the city came from the zip code', (tester) async {
      await _pumpPage(tester, _FakeZipCodeRepository());
      await _typeZipCode(tester, _joaoHomeZipCode);

      expect(await _validate(tester), isTrue);

      expect(_textOf(tester, MembershipRequestKeys.city), 'Ji-Paraná');
      expect(find.text(S.chooseStateAndCity), findsNothing);
    });

    // REQ-006: João submits with an incomplete zip code (7690000): no lookup, warning to choose state and city
    testWidgets('should warn when the zip code is incomplete', (tester) async {
      final repository = _FakeZipCodeRepository();
      await _pumpPage(tester, repository);
      await _typeZipCode(tester, _incompleteZipCode);

      expect(await _validate(tester), isFalse);

      expect(repository.calls, isEmpty);
      expect(_cityWarning(), findsOneWidget);
    });

    // REQ-006: João submits after a zip code that finds no city: warning to choose state and city
    testWidgets('should warn when the zip code lookup fails', (tester) async {
      final repository = _FakeZipCodeRepository(const {});
      await _pumpPage(tester, repository);
      await _typeZipCode(tester, _joaoHomeZipCode);

      expect(await _validate(tester), isFalse);

      expect(repository.calls, hasLength(1));
      expect(_cityWarning(), findsOneWidget);
    });

    // REQ-006: João submits while the zip code is being looked up: warning, which goes away when Ji-Paraná arrives
    testWidgets('should clear the warning when the city arrives after it', (tester) async {
      final repository = _FakeZipCodeRepository();
      final answer = repository.hold(_joaoHomeZipCode);
      await _pumpPage(tester, repository);
      await tester.enterText(_editableIn(MembershipRequestKeys.zipCode), _joaoHomeZipCode);
      await _pumpWhileSearching(tester);

      expect(_form(tester).validate(), isFalse);
      await _pumpWhileSearching(tester);
      expect(_cityWarning(), findsOneWidget);

      answer.complete(const Result<City>.success(_jiParana));
      await tester.pumpAndSettle();

      expect(_textOf(tester, MembershipRequestKeys.city), 'Ji-Paraná');
      expect(find.text(S.chooseStateAndCity), findsNothing);
    });

    // REQ-006: after the warning, João types a zip code of Ji-Paraná: city "Ji-Paraná" and the warning goes away
    testWidgets('should clear the warning when a found zip code is typed after it', (tester) async {
      await _pumpPage(tester, _FakeZipCodeRepository());
      expect(await _validate(tester), isFalse);
      expect(_cityWarning(), findsOneWidget);

      await _typeZipCode(tester, _joaoHomeZipCode);

      expect(_textOf(tester, MembershipRequestKeys.city), 'Ji-Paraná');
      expect(find.text(S.chooseStateAndCity), findsNothing);
    });

    // REQ-006: João opens the screen and has not tried to submit yet: no warning
    testWidgets('should not warn before the form is validated', (tester) async {
      await _pumpPage(tester, _FakeZipCodeRepository());

      expect(find.text(S.chooseStateAndCity), findsNothing);
    });
  });
}
