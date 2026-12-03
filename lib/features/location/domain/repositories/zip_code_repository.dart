import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';
import 'package:lions_club_points/features/location/domain/entities/zip_code.dart';

abstract interface class ZipCodeRepository {
  Future<Result<City>> findCity(ZipCode zipCode);
}
