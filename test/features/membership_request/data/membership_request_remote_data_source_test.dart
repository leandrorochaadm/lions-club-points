import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/membership_request/data/datasources/membership_request_remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_outcome.dart';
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
  _FakeSupabase({this.answer = 'submitted', this.status = 200, this.error});

  final String answer;
  final int status;
  final Map<String, dynamic>? error;

  final List<_Call> calls = [];

  SupabaseClient get client => SupabaseClient(
    'https://exemplo.supabase.co',
    'chave-de-teste',
    httpClient: MockClient((request) async {
      calls.add(_Call(request.method, request.url, request.body.isEmpty ? null : jsonDecode(request.body)));

      return http.Response.bytes(
        utf8.encode(jsonEncode(error ?? answer)),
        status,
        headers: {'content-type': 'application/json; charset=utf-8'},
        // The SDK reads `response.request` while parsing the body.
        request: request,
      );
    }),
  );
}

Future<MembershipRequestOutcome> _submit(_FakeSupabase fake) => MembershipRequestRemoteDataSource(
  fake.client,
).submit(clubId: 'club-de', fullName: 'João Silva', whatsApp: '69999990001', password: 'abcdefgh');

void main() {
  group('MembershipRequestRemoteDataSource', () {
    // REQ-010: the request of "João Silva" is sent with Club, name, WhatsApp and password
    test('should call submit_membership_request with the request fields', () async {
      final fake = _FakeSupabase();

      final outcome = await _submit(fake);

      expect(fake.calls, hasLength(1));
      expect(fake.calls.single.method, 'POST');
      expect(fake.calls.single.uri.path, endsWith('/rpc/submit_membership_request'));
      expect(fake.calls.single.body, {
        'p_club_id': 'club-de',
        'p_full_name': 'João Silva',
        'p_whatsapp': '69999990001',
        'p_password': 'abcdefgh',
      });
      expect(outcome, MembershipRequestOutcome.submitted);
    });

    // REQ-010: an unknown answer from the server becomes a typed exception
    test('should throw an AppException when the outcome is unknown', () async {
      final fake = _FakeSupabase(answer: 'whatever');

      await expectLater(_submit(fake), throwsA(isA<AppException>()));
    });

    // REQ-010: a server error while sending the request becomes a typed exception
    test('should throw an AppException when the server fails', () async {
      final fake = _FakeSupabase(status: 500, error: const {'code': 'XX000', 'message': 'internal error'});

      await expectLater(_submit(fake), throwsA(isA<AppException>()));
    });

    // REQ-011: "Maria Souza" active in the Club, a new person asks for "Maria Souza": the answer is duplicate_name
    test('should read duplicate_name as duplicateName', () async {
      final fake = _FakeSupabase(answer: 'duplicate_name');

      final outcome = await _submit(fake);

      expect(fake.calls, hasLength(1));
      expect(outcome, MembershipRequestOutcome.duplicateName);
    });
  });
}
