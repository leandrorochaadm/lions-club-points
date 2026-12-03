import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club_lookup/presentation/widgets/club_lookup_section.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';
import 'package:lions_club_points/features/location/domain/entities/zip_code.dart';
import 'package:lions_club_points/features/location/domain/repositories/zip_code_repository.dart';
import 'package:lions_club_points/features/location/domain/usecases/find_city_by_zip_code.dart';
import 'package:lions_club_points/features/location/presentation/providers/location_providers.dart';
import 'package:lions_club_points/features/membership_request/presentation/pages/membership_request_page.dart';

import '../../../../helpers/pump_app.dart';

const _jiParana = City(ibgeCode: '1100122', name: 'Ji-Paraná', stateCode: 'RO');
const _presidenteMedici = City(ibgeCode: '1100254', name: 'Presidente Médici', stateCode: 'RO');

const _joaoHomeZipCode = '76900000';
const _pedroClubZipCode = '76907000';

class _FakeZipCodeRepository implements ZipCodeRepository {
  _FakeZipCodeRepository([this.cities = const {_joaoHomeZipCode: _jiParana, _pedroClubZipCode: _jiParana}]);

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

Future<void> _pump(WidgetTester tester, _FakeZipCodeRepository repository, Widget child) async {
  await pumpApp(
    tester,
    child,
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [findCityByZipCodeProvider.overrideWithValue(FindCityByZipCode(repository))],
    ),
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Future<void> _pumpPage(WidgetTester tester, _FakeZipCodeRepository repository) =>
    _pump(tester, repository, const MembershipRequestPage());

/// Mounts the section alone, to observe what it hands to the page.
Future<void> _pumpSection(WidgetTester tester, _FakeZipCodeRepository repository, List<Object?> received) => _pump(
  tester,
  repository,
  Scaffold(
    body: SingleChildScrollView(child: ClubLookupSection(onCityChanged: received.add)),
  ),
);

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

Finder _editableIn(Key key) => find.descendant(of: find.byKey(key), matching: find.byType(EditableText));

String _textOf(WidgetTester tester, Key key) => tester.widget<EditableText>(_editableIn(key)).controller.text;

Finder _searchingInCityField() =>
    find.descendant(of: find.byKey(MembershipRequestKeys.city), matching: find.text(S.searchingCity));

void _expectEmptyStateAndCity(WidgetTester tester) {
  expect(_textOf(tester, MembershipRequestKeys.state), isEmpty);
  expect(_textOf(tester, MembershipRequestKeys.city), isEmpty);
  expect(find.text(S.searchingCity), findsNothing);
}

void main() {
  group('ClubLookupSection', () {
    // REQ-005: João types a zip code of Ji-Paraná: state "RO" and city "Ji-Paraná", IBGE code 1100122
    testWidgets('should fill state and city when a found zip code is typed', (tester) async {
      final repository = _FakeZipCodeRepository();
      final received = <Object?>[];
      await _pumpSection(tester, repository, received);

      await _typeZipCode(tester, _joaoHomeZipCode);

      expect(repository.calls, const [ZipCode(digits: _joaoHomeZipCode)]);
      expect(_textOf(tester, MembershipRequestKeys.zipCode), '76900-000');
      expect(_textOf(tester, MembershipRequestKeys.state), 'RO');
      expect(_textOf(tester, MembershipRequestKeys.city), 'Ji-Paraná');
      expect(received, const [_jiParana]);
      expect((received.single! as City).ibgeCode, '1100122');
    });

    // REQ-005: João types his home zip code and Pedro the club zip code, both in Ji-Paraná: same list of clubs
    testWidgets('should resolve the same city ibge code for two zip codes of the same city', (tester) async {
      final repository = _FakeZipCodeRepository();
      final received = <Object?>[];
      await _pumpSection(tester, repository, received);

      await _typeZipCode(tester, _joaoHomeZipCode);
      expect(_textOf(tester, MembershipRequestKeys.city), 'Ji-Paraná');
      await _typeZipCode(tester, _pedroClubZipCode);

      expect(repository.calls, const [ZipCode(digits: _joaoHomeZipCode), ZipCode(digits: _pedroClubZipCode)]);
      expect(_textOf(tester, MembershipRequestKeys.city), 'Ji-Paraná');
      expect(received.whereType<City>().map((city) => city.ibgeCode), ['1100122', '1100122']);
    });

    // REQ-005: while looking up the zip code, the city field shows that it is loading
    testWidgets('should show searching in the city field while looking up the zip code', (tester) async {
      final repository = _FakeZipCodeRepository();
      final answer = repository.hold(_joaoHomeZipCode);
      await _pumpPage(tester, repository);

      await tester.enterText(_editableIn(MembershipRequestKeys.zipCode), _joaoHomeZipCode);
      await _pumpWhileSearching(tester);

      expect(_searchingInCityField(), findsOneWidget);
      expect(_textOf(tester, MembershipRequestKeys.city), isEmpty);

      answer.complete(const Result<City>.success(_jiParana));
      await tester.pumpAndSettle();

      expect(_textOf(tester, MembershipRequestKeys.city), 'Ji-Paraná');
      expect(find.text(S.searchingCity), findsNothing);
    });

    // REQ-005: the zip code is only used to find the city and is never kept: the page receives only the City
    testWidgets('should hand the page a City and never the zip code', (tester) async {
      final received = <Object?>[];
      await _pumpSection(tester, _FakeZipCodeRepository(), received);

      await _typeZipCode(tester, _joaoHomeZipCode);

      expect(received, hasLength(1));
      expect(received.single, isA<City>());
      expect(received.single, _jiParana);
    });

    // REQ-005: an incomplete zip code (7 digits) is not looked up
    testWidgets('should not look up when the zip code has fewer than 8 digits', (tester) async {
      final repository = _FakeZipCodeRepository();
      await _pumpPage(tester, repository);

      await _typeZipCode(tester, '7690000');

      expect(repository.calls, isEmpty);
      _expectEmptyStateAndCity(tester);
    });

    // REQ-005: changing the zip code after the city was found clears the city
    testWidgets('should clear the city when the zip code changes', (tester) async {
      final repository = _FakeZipCodeRepository();
      final received = <Object?>[];
      await _pumpSection(tester, repository, received);
      await _typeZipCode(tester, _joaoHomeZipCode);

      await _typeZipCode(tester, '7690000');

      expect(repository.calls, hasLength(1));
      expect(received, const [_jiParana, null]);
      _expectEmptyStateAndCity(tester);
    });

    // REQ-005: an older answer that arrives after the newest one is discarded
    testWidgets('should keep the newest lookup when an older answer arrives later', (tester) async {
      final repository = _FakeZipCodeRepository();
      final older = repository.hold(_joaoHomeZipCode);
      final newer = repository.hold(_pedroClubZipCode);
      final received = <Object?>[];
      await _pumpSection(tester, repository, received);

      await tester.enterText(_editableIn(MembershipRequestKeys.zipCode), _joaoHomeZipCode);
      await _pumpWhileSearching(tester);
      await tester.enterText(_editableIn(MembershipRequestKeys.zipCode), _pedroClubZipCode);
      await _pumpWhileSearching(tester);

      newer.complete(const Result<City>.success(_jiParana));
      await tester.pumpAndSettle();
      older.complete(const Result<City>.success(_presidenteMedici));
      await tester.pumpAndSettle();

      expect(repository.calls, hasLength(2));
      expect(_textOf(tester, MembershipRequestKeys.city), 'Ji-Paraná');
      expect(received, const [_jiParana]);
      expect(find.text(S.searchingCity), findsNothing);
    });

    // REQ-005: when the lookup fails, state and city stay empty and nothing is loading
    testWidgets('should leave state and city empty when the lookup fails', (tester) async {
      final repository = _FakeZipCodeRepository(const {});
      final received = <Object?>[];
      await _pumpSection(tester, repository, received);

      await _typeZipCode(tester, _joaoHomeZipCode);

      expect(repository.calls, hasLength(1));
      expect(received.whereType<City>(), isEmpty);
      expect(find.text(const ZipCodeNotFound().message), findsNothing);
      _expectEmptyStateAndCity(tester);
    });

    // REQ-005: state and city are filled by the zip code and cannot be typed
    testWidgets('should keep state and city read only', (tester) async {
      await _pumpPage(tester, _FakeZipCodeRepository());
      await _typeZipCode(tester, _joaoHomeZipCode);

      for (final key in [MembershipRequestKeys.state, MembershipRequestKeys.city]) {
        expect(tester.widget<EditableText>(_editableIn(key)).readOnly, isTrue);
        await tester.enterText(_editableIn(key), 'outro valor');
        await tester.pumpAndSettle();
      }

      expect(_textOf(tester, MembershipRequestKeys.state), 'RO');
      expect(_textOf(tester, MembershipRequestKeys.city), 'Ji-Paraná');
    });
  });
}
