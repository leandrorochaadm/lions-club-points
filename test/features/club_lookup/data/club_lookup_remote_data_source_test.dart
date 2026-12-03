import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/club_lookup/data/datasources/club_lookup_remote_data_source.dart';
import 'package:lions_club_points/features/club_lookup/data/models/city_club_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A captured request, to check what the data source asked the database for.
class _Call {
  _Call(this.method, this.uri, this.body);

  final String method;
  final Uri uri;
  final Object? body;
}

/// Fake server standing in for PostgREST.
class _FakeSupabase {
  _FakeSupabase({this.rows = const [], this.status = 200, this.error});

  final List<Map<String, dynamic>> rows;
  final int status;
  final Map<String, dynamic>? error;

  final List<_Call> calls = [];

  SupabaseClient get client => SupabaseClient(
    'https://exemplo.supabase.co',
    'chave-de-teste',
    httpClient: MockClient((request) async {
      calls.add(_Call(request.method, request.url, request.body.isEmpty ? null : jsonDecode(request.body)));

      return http.Response.bytes(
        utf8.encode(jsonEncode(error ?? rows)),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
        // The SDK reads `response.request` while parsing the body.
        request: request,
      );
    }),
  );
}

void main() {
  group('ClubLookupRemoteDataSource', () {
    // REQ-008: the clubs of Ji-Paraná are asked for by its IBGE code 1100122
    test('should call clubs_in_city with the city ibge code', () async {
      final fake = _FakeSupabase(
        rows: const [
          {'id': 'c1', 'name': 'Lions Clube Ji-Paraná Centro'},
          {'id': 'c2', 'name': 'Lions Clube de Ji-Paraná'},
        ],
      );

      final models = await ClubLookupRemoteDataSource(fake.client).clubsInCity('1100122');

      expect(fake.calls, hasLength(1));
      expect(fake.calls.single.method, 'POST');
      expect(fake.calls.single.uri.path, endsWith('/rpc/clubs_in_city'));
      expect(fake.calls.single.body, {'p_city_ibge_code': '1100122'});
      expect(models, const [
        CityClubModel(id: 'c1', name: 'Lions Clube Ji-Paraná Centro'),
        CityClubModel(id: 'c2', name: 'Lions Clube de Ji-Paraná'),
      ]);
    });

    // REQ-008: city without clubs: no models
    test('should return no models when the city has no club', () async {
      final fake = _FakeSupabase();

      final models = await ClubLookupRemoteDataSource(fake.client).clubsInCity('1100122');

      expect(models, isEmpty);
    });

    // REQ-008: a server error while looking up the clubs becomes a typed exception
    test('should throw an AppException when the server fails', () async {
      final fake = _FakeSupabase(status: 500, error: const {'code': 'XX000', 'message': 'internal error'});

      await expectLater(
        ClubLookupRemoteDataSource(fake.client).clubsInCity('1100122'),
        throwsA(isA<AppException>()),
      );
    });
  });
}
