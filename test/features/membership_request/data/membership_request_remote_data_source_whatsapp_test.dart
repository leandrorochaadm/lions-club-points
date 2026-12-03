import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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
  _FakeSupabase({required this.answer});

  final String answer;

  final List<_Call> calls = [];

  SupabaseClient get client => SupabaseClient(
    'https://exemplo.supabase.co',
    'chave-de-teste',
    httpClient: MockClient((request) async {
      calls.add(_Call(request.method, request.url, request.body.isEmpty ? null : jsonDecode(request.body)));

      return http.Response.bytes(
        utf8.encode(jsonEncode(answer)),
        200,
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
  group('MembershipRequestRemoteDataSource WhatsApp in use', () {
    // REQ-012: Maria asks to sign up with (69) 99999-0001, which belongs to João's access: the answer is whatsapp_in_use
    test('should read whatsapp_in_use as whatsAppInUse', () async {
      final fake = _FakeSupabase(answer: 'whatsapp_in_use');

      final outcome = await _submit(fake);

      expect(fake.calls, hasLength(1));
      expect(outcome, MembershipRequestOutcome.whatsAppInUse);
    });
  });
}
