import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/location/data/datasources/via_cep_remote_data_source.dart';
import 'package:lions_club_points/features/location/data/repositories/zip_code_repository_impl.dart';
import 'package:lions_club_points/features/location/domain/entities/city.dart';
import 'package:lions_club_points/features/location/domain/usecases/find_city_by_zip_code.dart';

const _notFoundMessage = 'CEP não encontrado. Escolha o estado e a cidade.';

void main() {
  group('FindCityByZipCode over ZipCodeRepositoryImpl', () {
    late List<Uri> calls;
    late FindCityByZipCode findCityByZipCode;

    setUp(() {
      calls = [];
      final client = MockClient((request) async {
        calls.add(request.url);
        const json = '{"cep":"01001-000","uf":"SP","localidade":"São Paulo","ibge":"3550308"}';
        return http.Response.bytes(
          utf8.encode(json),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });
      findCityByZipCode = FindCityByZipCode(ZipCodeRepositoryImpl(ViaCepRemoteDataSource(client)));
    });

    // REQ-101: zip code 01001-000, response with uf "SP", localidade "São Paulo" and ibge "3550308": city with IBGE code 3550308
    test('should return the city with IBGE code 3550308 when the zip code is 01001-000', () async {
      final result = await findCityByZipCode('01001-000');

      expect(calls, [Uri.parse('https://viacep.com.br/ws/01001000/json/')]);
      expect(result, const Success<City>(City(ibgeCode: '3550308', name: 'São Paulo', stateCode: 'SP')));
    });

    // REQ-101: zip code 0100100 with 7 digits: no call to ViaCEP, zip code not found notice
    test('should make no call and fail with ZipCodeNotFound when the zip code has 7 digits', () async {
      final result = await findCityByZipCode('0100100');

      expect(calls, isEmpty);
      expect(result, const Failed<City>(ZipCodeNotFound()));
      expect(result.failureOrNull!.message, _notFoundMessage);
    });

    // REQ-101: zip code 01001-0000 with 9 digits: no call to ViaCEP, zip code not found notice
    test('should make no call and fail with ZipCodeNotFound when the zip code has 9 digits', () async {
      final result = await findCityByZipCode('01001-0000');

      expect(calls, isEmpty);
      expect(result, const Failed<City>(ZipCodeNotFound()));
      expect(result.failureOrNull!.message, _notFoundMessage);
    });
  });
}
