import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/member_access/data/datasources/member_access_remote_data_source.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access_deletion_outcome.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A captured request, to check what the data source asked the database for.
class _Call {
  _Call(this.method, this.uri, this.body);

  final String method;
  final Uri uri;
  final String body;
}

/// Fake server standing in for PostgREST.
class _FakeSupabase {
  _FakeSupabase({this.answer = 'deleted', this.status = 200});

  final Object answer;
  final int status;

  final List<_Call> calls = [];

  MemberAccessRemoteDataSource get dataSource => MemberAccessRemoteDataSource(
    SupabaseClient(
      'https://exemplo.supabase.co',
      'chave-de-teste',
      httpClient: MockClient((request) async {
        calls.add(_Call(request.method, request.url, request.body));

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
  group('MemberAccessRemoteDataSource.deleteMine', () {
    // REQ-033: João deletes his access: the database is asked with no parameter, so only his own can be reached
    test('should call delete_my_member_access', () async {
      final fake = _FakeSupabase();

      final outcome = await fake.dataSource.deleteMine();

      expect(fake.calls.single.method, 'POST');
      expect(fake.calls.single.uri.path, endsWith('/rpc/${MemberAccessRemoteDataSource.deleteMineFunction}'));
      expect(fake.calls.single.uri.path, endsWith('/rpc/delete_my_member_access'));
      expect(fake.calls.single.uri.queryParameters, isEmpty);
      expect(fake.calls.single.body, anyOf(isEmpty, 'null', '{}'));
      expect(outcome, MemberAccessDeletionOutcome.deleted);
      expect(await _FakeSupabase(answer: 'no_access').dataSource.deleteMine(), MemberAccessDeletionOutcome.noAccess);
    });

    // REQ-033: a refusal of the database becomes a typed exception
    test('should map a refusal', () async {
      final fake = _FakeSupabase(status: 403, answer: const {'code': '42501', 'message': 'permission denied'});

      await expectLater(fake.dataSource.deleteMine(), throwsA(isA<AppException>()));
    });
  });
}
