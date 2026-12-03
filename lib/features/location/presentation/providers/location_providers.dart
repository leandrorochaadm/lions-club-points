import 'package:http/http.dart' as http;
import 'package:lions_club_points/features/location/data/datasources/via_cep_remote_data_source.dart';
import 'package:lions_club_points/features/location/data/repositories/zip_code_repository_impl.dart';
import 'package:lions_club_points/features/location/domain/repositories/zip_code_repository.dart';
import 'package:lions_club_points/features/location/domain/usecases/find_city_by_zip_code.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'location_providers.g.dart';

@Riverpod(keepAlive: true)
http.Client httpClient(Ref ref) {
  final client = http.Client();
  ref.onDispose(client.close);
  return client;
}

@Riverpod(keepAlive: true)
ViaCepRemoteDataSource viaCepRemoteDataSource(Ref ref) => ViaCepRemoteDataSource(ref.watch(httpClientProvider));

@Riverpod(keepAlive: true)
ZipCodeRepository zipCodeRepository(Ref ref) => ZipCodeRepositoryImpl(ref.watch(viaCepRemoteDataSourceProvider));

@riverpod
FindCityByZipCode findCityByZipCode(Ref ref) => FindCityByZipCode(ref.watch(zipCodeRepositoryProvider));
