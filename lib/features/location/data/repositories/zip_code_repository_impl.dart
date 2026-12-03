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
  Future<Result<City>> findCity(ZipCode zipCode) => guard(() async => (await _remote.fetch(zipCode.digits)).toEntity());
}
