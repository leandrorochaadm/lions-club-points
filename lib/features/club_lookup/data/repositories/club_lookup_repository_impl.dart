import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club_lookup/data/datasources/club_lookup_remote_data_source.dart';
import 'package:lions_club_points/features/club_lookup/domain/entities/city_club.dart';
import 'package:lions_club_points/features/club_lookup/domain/repositories/club_lookup_repository.dart';

class ClubLookupRepositoryImpl implements ClubLookupRepository {
  const ClubLookupRepositoryImpl(this._remote);

  final ClubLookupRemoteDataSource _remote;

  @override
  Future<Result<List<CityClub>>> clubsInCity(String cityIbgeCode) =>
      guard(() async => [for (final model in await _remote.clubsInCity(cityIbgeCode)) model.toEntity()]);
}
