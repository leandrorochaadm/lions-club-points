import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/access_link_fakes.dart';

/// A captured request, to check what the data source asked the database for.
class _Call {
  _Call(this.method, this.uri, this.body);

  final String method;
  final Uri uri;
  final String body;
}

/// Fake server standing in for PostgREST.
class _FakeSupabase {
  _FakeSupabase({this.answer = const [_row], this.status = 200});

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

const _linkColumns = <String, dynamic>{
  'id': 'l1',
  'club_id': 'club-modelo',
  'member_id': 'm-joao',
  'created_at': '2026-12-03T13:00:00.000Z',
  'used_at': null,
  'used_whatsapp': null,
  'revoked_at': null,
};

const _row = <String, dynamic>{..._linkColumns, 'token': 'tok-joao'};

const _serverError = {'code': 'XX000', 'message': 'internal error'};

const _refused = {'code': '42501', 'message': 'Este associado não é do seu clube.'};

void main() {
  group('AccessLinkRemoteDataSource', () {
    // REQ-047: the board issues the link of João: the request carries his id and the answer brings link and token
    test('should call issue_access_link with the member id and read link and token', () async {
      final fake = _FakeSupabase();

      final issued = await fake.dataSource.issue('m-joao');

      expect(fake.calls.single.method, 'POST');
      expect(fake.calls.single.uri.path, endsWith('/rpc/issue_access_link'));
      expect(jsonDecode(fake.calls.single.body), {'p_member_id': 'm-joao'});
      expect(issued, joaoIssuedLink());
    });

    // REQ-047: a server error while issuing becomes a typed exception
    test('should throw an AppException when the server fails', () async {
      final fake = _FakeSupabase(status: 500, answer: _serverError);

      await expectLater(fake.dataSource.issue('m-joao'), throwsA(isA<AppException>()));
    });

    // REQ-047: the board of Club A asks for the link of a Member of Club B: refused with 42501
    test('should throw a PermissionDeniedException when the server refuses with 42501', () async {
      final fake = _FakeSupabase(status: 403, answer: _refused);

      await expectLater(fake.dataSource.issue('m-bruno'), throwsA(isA<PermissionDeniedException>()));
    });

    // REQ-047: an empty answer or an answer without the token never becomes a link
    test('should throw an AppException when the answer has no row or no token', () async {
      final empty = _FakeSupabase(answer: const <Object>[]);
      final noToken = _FakeSupabase(answer: const [_linkColumns]);

      await expectLater(empty.dataSource.issue('m-joao'), throwsA(isA<AppException>()));
      await expectLater(noToken.dataSource.issue('m-joao'), throwsA(isA<AppException>()));
    });
  });
}
