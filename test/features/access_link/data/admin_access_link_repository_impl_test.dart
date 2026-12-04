import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/data/repositories/admin_access_link_repository_impl.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const _rowWithoutToken = <String, dynamic>{
  'id': 'l1',
  'club_id': 'c1',
  'member_id': 'm-sec',
  'created_at': '2026-12-04T13:00:00.000Z',
  'used_at': null,
  'used_whatsapp': null,
  'revoked_at': null,
};

const _refused = {'code': '42501', 'message': 'Só o administrador da plataforma pode fazer isto.'};

Future<Result<IssuedAccessLink>> _issue({required Object answer, int status = 200}) {
  final remote = AccessLinkRemoteDataSource(
    SupabaseClient(
      'https://exemplo.supabase.co',
      'chave-de-teste',
      httpClient: MockClient(
        (request) async => http.Response.bytes(
          utf8.encode(jsonEncode(answer)),
          status,
          headers: {'content-type': 'application/json; charset=utf-8'},
          // The SDK reads `response.request` while parsing the body.
          request: request,
        ),
      ),
    ),
  );
  return AdminAccessLinkRepositoryImpl(remote).issue(clubId: 'c1', memberId: 'm-sec');
}

void main() {
  group('AdminAccessLinkRepositoryImpl', () {
    // REQ-072: an answer without the token never becomes a link of the board member
    test('should return an unexpected failure when the answer has no token', () async {
      final result = await _issue(answer: const [_rowWithoutToken]);

      expect(result, const Failed<IssuedAccessLink>(UnexpectedFailure()));
    });

    // REQ-072: who is not the platform admin is refused with 42501
    test('should return permission denied when the server refuses with 42501', () async {
      final result = await _issue(answer: _refused, status: 403);

      expect(result, const Failed<IssuedAccessLink>(PermissionDenied()));
    });
  });
}
