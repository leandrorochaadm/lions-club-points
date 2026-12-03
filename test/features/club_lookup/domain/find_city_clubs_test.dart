import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:lions_club_points/features/club_lookup/domain/repositories/club_lookup_repository.dart';
import 'package:lions_club_points/features/club_lookup/domain/usecases/find_city_clubs.dart';

const _jiParana = '1100122';
const _centro = CityClub(id: 'c1', name: 'Lions Clube Ji-Paraná Centro');
const _deJiParana = CityClub(id: 'c2', name: 'Lions Clube de Ji-Paraná');

class _FakeClubLookupRepository implements ClubLookupRepository {
  _FakeClubLookupRepository(this.result);

  Result<List<CityClub>> result;
  final List<String> calls = [];

  @override
  Future<Result<List<CityClub>>> clubsInCity(String cityIbgeCode) async {
    calls.add(cityIbgeCode);
    return result;
  }
}

Future<List<CityClub>> _find(List<CityClub> clubs) async {
  final result = await FindCityClubs(_FakeClubLookupRepository(Result.success(clubs)))(_jiParana);
  expect(result, isA<Success<List<CityClub>>>());
  return result.valueOrNull!;
}

void main() {
  group('FindCityClubs', () {
    // REQ-008: Ji-Paraná with the clubs "Lions Clube Ji-Paraná Centro" and "Lions Clube de Ji-Paraná": 2 clubs, "Lions Clube de Ji-Paraná" first
    test('should put "Lions Clube de Ji-Paraná" first when the city has both Ji-Paraná clubs', () async {
      final clubs = await _find(const [_centro, _deJiParana]);

      expect(clubs, const [_deJiParana, _centro]);
    });

    // REQ-008: clubs are listed in alphabetical order, ignoring case and accents
    test('should ignore case and accents when sorting', () async {
      final clubs = await _find(const [
        CityClub(id: 'c1', name: 'Ágape'),
        CityClub(id: 'c2', name: 'abelha'),
        CityClub(id: 'c3', name: 'Zebra'),
      ]);

      expect([for (final club in clubs) club.name], ['abelha', 'Ágape', 'Zebra']);
    });

    // REQ-008: clubs with the same sort key keep a stable order, by name and then by id
    test('should keep a stable order when sort keys tie', () async {
      const accented = CityClub(id: 'c9', name: 'Lions Clube Ji-Paraná');
      const plainFirstId = CityClub(id: 'c1', name: 'lions clube ji-parana');
      const plainSecondId = CityClub(id: 'c2', name: 'lions clube ji-parana');
      const expected = [accented, plainFirstId, plainSecondId];

      expect(FindCityClubs.sortKey(accented.name), FindCityClubs.sortKey(plainFirstId.name));
      expect(await _find(const [plainSecondId, plainFirstId, accented]), expected);
      expect(await _find(const [plainFirstId, accented, plainSecondId]), expected);
    });

    // REQ-008: the sort key is the name in lower case, without accents and outer spaces
    test('should build the sort key without case, accents and outer spaces', () {
      expect(FindCityClubs.sortKey('  ÁÀÂÃÄ ÉÈÊË ÍÌÎÏ ÓÒÔÕÖ ÚÙÛÜ ÇÑ  '), 'aaaaa eeee iiii ooooo uuuu cn');
    });

    // REQ-008: city without clubs: empty list
    test('should return an empty list when the city has no club', () async {
      final repository = _FakeClubLookupRepository(const Result.success([]));

      final result = await FindCityClubs(repository)(_jiParana);

      expect(result, isA<Success<List<CityClub>>>());
      expect(result.valueOrNull, isEmpty);
      expect(repository.calls, [_jiParana]);
    });

    // REQ-008: the repository fails without internet: the same failure comes back
    test('should pass the failure through when the repository fails', () async {
      final repository = _FakeClubLookupRepository(const Result.failure(NetworkFailure()));

      final result = await FindCityClubs(repository)(_jiParana);

      expect(result, const Failed<List<CityClub>>(NetworkFailure()));
      expect(repository.calls, [_jiParana]);
    });

    // REQ-008: the clubs are looked up by the IBGE code of the chosen city
    test('should ask the repository for the given city ibge code', () async {
      final repository = _FakeClubLookupRepository(const Result.success([]));

      await FindCityClubs(repository)(_jiParana);

      expect(repository.calls, ['1100122']);
    });
  });
}
