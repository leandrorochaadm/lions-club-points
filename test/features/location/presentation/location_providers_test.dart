import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/features/location/data/datasources/via_cep_remote_data_source.dart';
import 'package:lions_club_points/features/location/data/repositories/zip_code_repository_impl.dart';
import 'package:lions_club_points/features/location/domain/usecases/find_city_by_zip_code.dart';
import 'package:lions_club_points/features/location/presentation/providers/location_providers.dart';

void main() {
  group('location providers', () {
    // REQ-101: the zip code lookup is wired from the HTTP client up to the use case
    test('should wire the zip code lookup', () {
      final client = MockClient((request) async => http.Response('{}', 200));
      final container = ProviderContainer(
        overrides: [httpClientProvider.overrideWithValue(client)],
      );
      addTearDown(container.dispose);

      expect(container.read(viaCepRemoteDataSourceProvider), isA<ViaCepRemoteDataSource>());
      expect(container.read(zipCodeRepositoryProvider), isA<ZipCodeRepositoryImpl>());
      expect(container.read(findCityByZipCodeProvider), isA<FindCityByZipCode>());
    });
  });
}
