import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/location/data/datasources/via_cep_remote_data_source.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';
import 'package:lions_club_points/features/location/domain/entities/zip_code.dart';
import 'package:lions_club_points/features/location/domain/repositories/zip_code_repository.dart';

class ZipCodeRepositoryImpl implements ZipCodeRepository {
  const ZipCodeRepositoryImpl(this._remote);

  final ViaCepRemoteDataSource _remote;

  @override
  // REQ-102: every failed lookup is reported as zip code not found.
  Future<Result<City>> findCity(ZipCode zipCode) async {
    final result = await guard(
      () async => (await _remote.fetch(zipCode.digits)).toEntity(),
      onNotFound: () => const ZipCodeNotFound(),
    );
    return switch (result) {
      Success<City>() => result,
      Failed<City>() => const Result<City>.failure(ZipCodeNotFound()),
    };
  }
}
