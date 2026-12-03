import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';

/// Read access to the clubs of a city.
abstract interface class ClubLookupRepository {
  Future<Result<List<CityClub>>> clubsInCity(String cityIbgeCode);
}
