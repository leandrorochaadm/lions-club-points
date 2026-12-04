import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/membership_request/data/datasources/membership_request_remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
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
  _FakeSupabase({this.answer, this.status = 200, this.error});

  final String? answer;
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

Future<MembershipRequestStatus?> _signInStatus(_FakeSupabase fake) =>
    MembershipRequestRemoteDataSource(fake.client).signInStatus(whatsApp: '69999990001', password: 'abcdefgh');

void main() {
  group('MembershipRequestRemoteDataSource.signInStatus', () {
    // REQ-002: João's request awaits approval: the check sends WhatsApp and password and reads pending
    test('should call membership_request_sign_in_status and read pending', () async {
      final fake = _FakeSupabase(answer: 'pending');

      final status = await _signInStatus(fake);

      expect(fake.calls, hasLength(1));
      expect(fake.calls.single.method, 'POST');
      expect(fake.calls.single.uri.path, endsWith('/rpc/membership_request_sign_in_status'));
      expect(fake.calls.single.body, {'p_whatsapp': '69999990001', 'p_password': 'abcdefgh'});
      expect(status, MembershipRequestStatus.pending);
    });

    // REQ-002: wrong password or a number without request answers nothing
    test('should return null when no request matches', () async {
      expect(await _signInStatus(_FakeSupabase()), isNull);
    });

    // REQ-002: an unknown status from the server becomes a typed exception
    test('should throw an AppException when the status is unknown', () async {
      await expectLater(_signInStatus(_FakeSupabase(answer: 'whatever')), throwsA(isA<AppException>()));
    });

    // REQ-002: a server error on the check becomes a typed exception
    test('should throw an AppException when the server fails', () async {
      final fake = _FakeSupabase(status: 500, error: const {'code': 'XX000', 'message': 'internal error'});

      await expectLater(_signInStatus(fake), throwsA(isA<AppException>()));
    });
  });
}
