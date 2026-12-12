import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:lions_club_points/features/club_lookup/domain/repositories/club_lookup_repository.dart';
import 'package:lions_club_points/features/club_lookup/presentation/providers/club_lookup_providers.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';
import 'package:lions_club_points/features/location/domain/entities/zip_code.dart';
import 'package:lions_club_points/features/location/domain/repositories/zip_code_repository.dart';
import 'package:lions_club_points/features/location/domain/usecases/find_city_by_zip_code.dart';
import 'package:lions_club_points/features/location/presentation/providers/location_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppSelectableTile;

import 'pump_app.dart';

const jiParana = City(ibgeCode: '1100122', name: 'Ji-Paraná', stateCode: 'RO');
const presidenteMedici = City(ibgeCode: '1100254', name: 'Presidente Médici', stateCode: 'RO');

const joaoHomeZipCode = '76900000';
const pedroClubZipCode = '76907000';
const presidenteMediciZipCode = '76920000';

const clubCentro = CityClub(id: 'club-centro', name: 'Lions Clube Ji-Paraná Centro');
const clubDe = CityClub(id: 'club-de', name: 'Lions Clube de Ji-Paraná');

class FakeZipCodeRepository implements ZipCodeRepository {
  static const Map<String, City> _cities = {
    joaoHomeZipCode: jiParana,
    pedroClubZipCode: jiParana,
    presidenteMediciZipCode: presidenteMedici,
  };

  @override
  Future<Result<City>> findCity(ZipCode zipCode) {
    final city = _cities[zipCode.digits];
    return Future.value(city == null ? const Result<City>.failure(ZipCodeNotFound()) : Result<City>.success(city));
  }
}

class FakeClubLookupRepository implements ClubLookupRepository {
  /// Clubs by city IBGE code, deliberately out of alphabetical order.
  final Map<String, List<CityClub>> clubs = {
    '1100122': const [clubCentro, clubDe],
  };

  /// Cities whose answer is held until the test completes it.
  final Map<String, Completer<Result<List<CityClub>>>> pending = {};

  /// When set, every lookup that is not held fails with it.
  Failure? failure;

  final List<String> calls = [];

  Completer<Result<List<CityClub>>> hold(String cityIbgeCode) =>
      pending[cityIbgeCode] = Completer<Result<List<CityClub>>>();

  @override
  Future<Result<List<CityClub>>> clubsInCity(String cityIbgeCode) {
    calls.add(cityIbgeCode);
    final held = pending[cityIbgeCode];
    if (held != null) return held.future;
    final error = failure;
    if (error != null) return Future.value(Result<List<CityClub>>.failure(error));
    return Future.value(Result<List<CityClub>>.success(clubs[cityIbgeCode] ?? const []));
  }
}

Future<void> pumpClubLookup(WidgetTester tester, FakeClubLookupRepository clubRepository, Widget child) async {
  await pumpApp(
    tester,
    child,
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        findCityByZipCodeProvider.overrideWithValue(FindCityByZipCode(FakeZipCodeRepository())),
        clubLookupRepositoryProvider.overrideWithValue(clubRepository),
      ],
    ),
  );
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
}

Finder _zipCodeInput() =>
    find.descendant(of: find.byKey(MembershipRequestKeys.zipCode), matching: find.byType(EditableText));

Future<void> typeZipCode(WidgetTester tester, String text) async {
  await tester.enterText(_zipCodeInput(), text);
  await tester.pumpAndSettle();
}

/// Types the zip code advancing time without settling: the loading skeleton never stops animating.
Future<void> typeZipCodeWithoutSettling(WidgetTester tester, String text) async {
  await tester.enterText(_zipCodeInput(), text);
  await pumpWhileLoading(tester);
}

Future<void> pumpWhileLoading(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
  await tester.pump();
}

Future<void> tapVisible(WidgetTester tester, Key key) async {
  await tester.ensureVisible(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

/// Id of the club marked in the list, `null` when none is.
String? chosenClubId(WidgetTester tester) {
  final chosen = tester.widgetList<AppSelectableTile>(find.byType(AppSelectableTile)).where((tile) => tile.selected);
  if (chosen.isEmpty) return null;
  final key = chosen.single.key! as ValueKey<String>;
  return key.value.substring((MembershipRequestKeys.club('') as ValueKey<String>).value.length);
}
