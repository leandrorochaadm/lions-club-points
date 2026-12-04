import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/member_access/data/datasources/member_access_remote_data_source.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Fake server standing in for PostgREST.
class _FakeSupabase {
  _FakeSupabase({this.answer = const <Object>[], this.status = 200});

  final Object answer;
  final int status;

  final List<http.Request> requests = [];

  MemberAccessRemoteDataSource get dataSource => MemberAccessRemoteDataSource(
    SupabaseClient(
      'https://exemplo.supabase.co',
      'chave-de-teste',
      httpClient: MockClient((request) async {
        requests.add(request);

        return http.Response.bytes(
          utf8.encode(jsonEncode(answer)),
          status,
          headers: {'content-type': 'application/json; charset=utf-8'},
          // The SDK reads `response.request` while parsing the body.
          request: request,
        );
      }),
    ),
  );
}

void main() {
  group('MemberAccessRemoteDataSource.whatsAppOf', () {
    // REQ-041: the board of the Club of João reads his WhatsApp, 69999990001, from member_access
    test('should read the WhatsApp of a member from member_access', () async {
      final fake = _FakeSupabase(
        answer: const [
          {'whatsapp': '69999990001'},
        ],
      );

      final whatsApp = await fake.dataSource.whatsAppOf('m1');

      expect(whatsApp, '69999990001');
      final request = fake.requests.single;
      expect(request.method, 'GET');
      expect(request.url.path, '/rest/v1/member_access');
      expect(request.url.queryParameters, {'select': 'whatsapp', 'member_id': 'eq.m1'});
      expect(MemberAccessRemoteDataSource.memberAccessTable, 'member_access');
      expect(MemberAccessRemoteDataSource.memberIdColumn, 'member_id');
      expect(MemberAccessRemoteDataSource.whatsAppColumn, 'whatsapp');
    });

    // REQ-041: the board of another Club looks for João: the server returns no row and the result is null
    test('should return null when the server returns no row', () async {
      expect(await _FakeSupabase().dataSource.whatsAppOf('m1'), isNull);
    });

    // REQ-041: a server error while reading the WhatsApp becomes a typed exception
    test('should throw an AppException when the server fails', () async {
      final fake = _FakeSupabase(status: 500, answer: const {'code': 'XX000', 'message': 'internal error'});

      await expectLater(fake.dataSource.whatsAppOf('m1'), throwsA(isA<AppException>()));
    });
  });
}
