import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../helpers/access_link_fakes.dart';

const _row = <String, dynamic>{
  'id': 'l1',
  'club_id': 'club-modelo',
  'member_id': 'm-joao',
  'created_at': '2026-12-03T13:00:00.000Z',
  'used_at': null,
  'used_whatsapp': null,
  'revoked_at': null,
  'token': 'tok-joao',
};

void main() {
  group('AccessLinkRemoteDataSource.adminIssue', () {
    // REQ-072: the platform admin generates the link of a board member: the request carries club and member, and the
    // answer brings link and token
    test('should call admin_issue_access_link with the club and the member and read the token', () async {
      final requests = <http.Request>[];
      final dataSource = AccessLinkRemoteDataSource(
        SupabaseClient(
          'https://exemplo.supabase.co',
          'chave-de-teste',
          httpClient: MockClient((request) async {
            requests.add(request);
            return http.Response.bytes(
              utf8.encode(jsonEncode(const [_row])),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
              // The SDK reads `response.request` while parsing the body.
              request: request,
            );
          }),
        ),
      );

      final issued = await dataSource.adminIssue(clubId: 'club-modelo', memberId: 'm-joao');

      expect(requests.single.method, 'POST');
      expect(requests.single.url.path, endsWith('/rpc/admin_issue_access_link'));
      expect(jsonDecode(requests.single.body), {'p_club_id': 'club-modelo', 'p_member_id': 'm-joao'});
      expect(issued, joaoIssuedLink());
    });
  });
}
