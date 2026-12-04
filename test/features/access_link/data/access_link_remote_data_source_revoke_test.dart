import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_revoke_outcome.dart';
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
  _FakeSupabase({this.answer = 'revoked', this.status = 200});

  final Object answer;
  final int status;

  final List<_Call> calls = [];

  AccessLinkRemoteDataSource get dataSource => AccessLinkRemoteDataSource(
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

const _refusal = {'code': '42501', 'message': 'Este link não é do seu clube.'};

void main() {
  group('AccessLinkRemoteDataSource.revoke', () {
    // REQ-049: the board cancels João's active link: the request carries the link id
    test('should call revoke_access_link with the link id', () async {
      final fake = _FakeSupabase();

      final outcome = await fake.dataSource.revoke('l1');

      expect(fake.calls.single.method, 'POST');
      expect(fake.calls.single.uri.path, endsWith('/rpc/revoke_access_link'));
      expect(jsonDecode(fake.calls.single.body), {'p_link_id': 'l1'});
      expect(outcome, AccessLinkRevokeOutcome.revoked);
    });

    // REQ-049: a link that is no longer active is read as an outcome
    test('should read not_active', () async {
      expect(await _FakeSupabase(answer: 'not_active').dataSource.revoke('l1'), AccessLinkRevokeOutcome.notActive);
    });

    // REQ-049: the refusal of the database becomes a permission exception
    test('should map a refusal', () async {
      final fake = _FakeSupabase(status: 403, answer: _refusal);

      await expectLater(fake.dataSource.revoke('l1'), throwsA(isA<PermissionDeniedException>()));
    });
  });
}
