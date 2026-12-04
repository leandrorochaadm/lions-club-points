import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';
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
  _FakeSupabase({this.answer = 'active', this.status = 200});

  final Object? answer;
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

const _serverError = {'code': 'XX000', 'message': 'internal error'};

void main() {
  group('AccessLinkRemoteDataSource.preview', () {
    // REQ-017: opening the link asks the database for its status, sending the token
    test('should call access_link_preview with the token', () async {
      final fake = _FakeSupabase();

      await fake.dataSource.preview('tok');

      expect(fake.calls.single.method, 'POST');
      expect(fake.calls.single.uri.path, endsWith('/rpc/access_link_preview'));
      expect(jsonDecode(fake.calls.single.body), {'p_token': 'tok'});
    });

    // REQ-017: the database answers active, used, expired or revoked
    test('should read the status of the link', () async {
      const answers = {
        'active': AccessLinkStatus.active,
        'used': AccessLinkStatus.used,
        'expired': AccessLinkStatus.expired,
        'revoked': AccessLinkStatus.revoked,
      };
      for (final MapEntry(key: answer, value: status) in answers.entries) {
        expect(await _FakeSupabase(answer: answer).dataSource.preview('tok'), status, reason: answer);
      }
    });

    // REQ-017: the database answers nothing for an unknown link
    test('should read null for an unknown link', () async {
      expect(await _FakeSupabase(answer: null).dataSource.preview('tok'), isNull);
    });

    // REQ-017: an unknown answer of the database becomes a typed exception
    test('should throw an AppException for an unknown answer', () async {
      await expectLater(_FakeSupabase(answer: 'gone').dataSource.preview('tok'), throwsA(isA<AppException>()));
    });

    // REQ-017: a server error while checking the link becomes a typed exception
    test('should throw an AppException when the server fails', () async {
      final fake = _FakeSupabase(status: 500, answer: _serverError);

      await expectLater(fake.dataSource.preview('tok'), throwsA(isA<AppException>()));
    });
  });
}
