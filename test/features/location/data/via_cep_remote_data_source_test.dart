import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/location/data/datasources/via_cep_remote_data_source.dart';

void main() {
  group('ViaCepRemoteDataSource', () {
    // REQ-101: a UTF-8 response without charset keeps the accents of the city name
    test('should keep accents when the response has no charset', () async {
      const json = '{"cep":"01001-000","uf":"SP","localidade":"São Paulo","ibge":"3550308"}';
      final dataSource = ViaCepRemoteDataSource(
        MockClient((request) async => http.Response.bytes(utf8.encode(json), 200)),
      );

      final address = await dataSource.fetch('01001000');

      expect(address.toEntity().name, 'São Paulo');
    });
  });

  group('ViaCepRemoteDataSource failures', () {
    ViaCepRemoteDataSource dataSourceAnswering(String body, int status) =>
        ViaCepRemoteDataSource(MockClient((request) async => http.Response(body, status)));

    // REQ-102: response {"erro": true} (boolean) means the zip code was not found
    test('should throw NotFoundException when the response has erro true', () async {
      final dataSource = dataSourceAnswering('{"erro": true}', 200);

      await expectLater(dataSource.fetch('99999999'), throwsA(isA<NotFoundException>()));
    });

    // REQ-102: response {"erro": "true"} (text) means the zip code was not found
    test('should throw NotFoundException when the response has erro as text "true"', () async {
      final dataSource = dataSourceAnswering('{"erro": "true"}', 200);

      await expectLater(dataSource.fetch('99999999'), throwsA(isA<NotFoundException>()));
    });

    // REQ-102: response with status 400 and an HTML body means the zip code was not found
    test('should throw NotFoundException when the response status is 400', () async {
      final dataSource = dataSourceAnswering('<h2>Bad Request</h2>', 400);

      await expectLater(dataSource.fetch('99999999'), throwsA(isA<NotFoundException>()));
    });

    // REQ-102: response with status 503 and an HTML body means ViaCEP is down
    test('should throw NetworkException when the response status is 503', () async {
      final dataSource = dataSourceAnswering('<h2>Service Unavailable</h2>', 503);

      await expectLater(dataSource.fetch('01001000'), throwsA(isA<NetworkException>()));
    });

    // REQ-102: ViaCEP does not answer
    test('should throw NetworkException when ViaCEP does not answer', () async {
      final dataSource = ViaCepRemoteDataSource(
        MockClient((request) async => throw http.ClientException('Failed to fetch')),
      );

      await expectLater(dataSource.fetch('01001000'), throwsA(isA<NetworkException>()));
    });

    // REQ-102: ViaCEP does not answer within the timeout
    test('should throw NetworkException when ViaCEP takes longer than the timeout', () async {
      final dataSource = ViaCepRemoteDataSource(
        MockClient((request) => Completer<http.Response>().future),
        timeout: const Duration(milliseconds: 10),
      );

      await expectLater(dataSource.fetch('01001000'), throwsA(isA<NetworkException>()));
    });
  });
}
