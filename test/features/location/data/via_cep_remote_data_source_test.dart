import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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
}
