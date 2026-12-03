import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:lions_club_points/features/club_lookup/domain/repositories/club_lookup_repository.dart';

/// Lists the clubs of a city in alphabetical order.
class FindCityClubs {
  const FindCityClubs(this._repository);

  final ClubLookupRepository _repository;

  static const Map<String, String> _unaccented = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'ä': 'a',
    'é': 'e',
    'è': 'e',
    'ê': 'e',
    'ë': 'e',
    'í': 'i',
    'ì': 'i',
    'î': 'i',
    'ï': 'i',
    'ó': 'o',
    'ò': 'o',
    'ô': 'o',
    'õ': 'o',
    'ö': 'o',
    'ú': 'u',
    'ù': 'u',
    'û': 'u',
    'ü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };

  // REQ-008: clubs of the city in alphabetical order, ignoring case and accents.
  Future<Result<List<CityClub>>> call(String cityIbgeCode) async {
    final result = await _repository.clubsInCity(cityIbgeCode);
    return switch (result) {
      Success(:final value) => Result.success([...value]..sort(_compare)),
      Failed() => result,
    };
  }

  /// The name in lower case, without accents and outer spaces.
  static String sortKey(String name) =>
      name.trim().toLowerCase().split('').map((char) => _unaccented[char] ?? char).join();

  // REQ-008: ties fall back to the original name and then the id, so the order is stable.
  static int _compare(CityClub a, CityClub b) {
    final byKey = sortKey(a.name).compareTo(sortKey(b.name));
    if (byKey != 0) return byKey;
    final byName = a.name.compareTo(b.name);
    return byName != 0 ? byName : a.id.compareTo(b.id);
  }
}
