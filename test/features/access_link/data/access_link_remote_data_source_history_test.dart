import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_removal_outcome.dart';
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
  _FakeSupabase({this.answer = 'removed', this.status = 200});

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

Map<String, dynamic> _row(String id, {required bool holdsAccess, String? usedAt, String? usedWhatsApp}) => {
  'id': id,
  'club_id': 'club-modelo',
  'member_id': 'm-joao',
  'created_at': '2026-12-03T11:00:00+00:00',
  'used_at': usedAt,
  'used_whatsapp': usedWhatsApp,
  'revoked_at': null,
  'holds_access': holdsAccess,
};

void main() {
  group('AccessLinkRemoteDataSource.history', () {
    // REQ-050: the board opens João's links: the request carries the member id and the order is kept
    test('should list the member links', () async {
      final fake = _FakeSupabase(
        answer: [
          _row('l-new', holdsAccess: false),
          _row('l-used', holdsAccess: true, usedAt: '2026-12-03T12:00:00+00:00', usedWhatsApp: '69977770009'),
        ],
      );

      final entries = await fake.dataSource.history('m-joao');

      expect(fake.calls.single.method, 'POST');
      expect(fake.calls.single.uri.path, endsWith('/rpc/member_access_links'));
      expect(jsonDecode(fake.calls.single.body), {'p_member_id': 'm-joao'});
      expect(entries.map((entry) => entry.link.id), ['l-new', 'l-used']);
      expect(entries.map((entry) => entry.holdsAccess), [false, true]);
      expect(entries.last.link.usedAt, DateTime.utc(2026, 12, 3, 12));
      expect(entries.last.link.usedWhatsApp, '69977770009');
    });

    // REQ-050: a member without links has an empty list
    test('should read an empty list', () async {
      expect(await _FakeSupabase(answer: <Object>[]).dataSource.history('m-joao'), isEmpty);
    });

    // REQ-050: the refusal to list becomes a permission exception
    test('should map a refusal to list', () async {
      final fake = _FakeSupabase(status: 403, answer: _refusal);

      await expectLater(fake.dataSource.history('m-joao'), throwsA(isA<PermissionDeniedException>()));
    });
  });

  group('AccessLinkRemoteDataSource.removeAccess', () {
    // REQ-050: the board removes the access of João's used link: the request carries the link id
    test('should call remove_member_access with the link id', () async {
      final fake = _FakeSupabase();

      final outcome = await fake.dataSource.removeAccess('l-used');

      expect(fake.calls.single.method, 'POST');
      expect(fake.calls.single.uri.path, endsWith('/rpc/remove_member_access'));
      expect(jsonDecode(fake.calls.single.body), {'p_link_id': 'l-used'});
      expect(outcome, AccessRemovalOutcome.removed);
    });

    // REQ-050: a link that holds no access is read as an outcome
    test('should read no_access', () async {
      expect(
        await _FakeSupabase(answer: 'no_access').dataSource.removeAccess('l-used'),
        AccessRemovalOutcome.noAccess,
      );
    });

    // REQ-050: the refusal of the database becomes a permission exception
    test('should map a refusal', () async {
      final fake = _FakeSupabase(status: 403, answer: _refusal);

      await expectLater(fake.dataSource.removeAccess('l-used'), throwsA(isA<PermissionDeniedException>()));
    });
  });
}
