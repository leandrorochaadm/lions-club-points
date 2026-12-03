import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';
import 'package:lions_club_points/features/location/domain/entities/zip_code.dart';
import 'package:lions_club_points/features/location/domain/repositories/zip_code_repository.dart';

class FindCityByZipCode {
  const FindCityByZipCode(this._repository);

  final ZipCodeRepository _repository;

  // REQ-101: a zip code out of format is not found, without any lookup.
  Future<Result<City>> call(String rawZipCode) async {
    final zipCode = ZipCode.tryParse(rawZipCode);
    if (zipCode == null) return const Result<City>.failure(ZipCodeNotFound());
    return _repository.findCity(zipCode);
  }
}
