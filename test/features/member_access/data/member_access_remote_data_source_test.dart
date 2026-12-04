import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/member_access/data/datasources/member_access_remote_data_source.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Fake server standing in for PostgREST.
class _FakeSupabase {
  _FakeSupabase({this.answer = const <Object>[], this.status = 200});

  final Object answer;
  final int status;

  final List<Uri> urls = [];

  MemberAccessRemoteDataSource get dataSource => MemberAccessRemoteDataSource(
    SupabaseClient(
      'https://exemplo.supabase.co',
      'chave-de-teste',
      httpClient: MockClient((request) async {
        urls.add(request.url);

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
  group('MemberAccessRemoteDataSource', () {
    // REQ-001: João reads his own access with member, name, Club, slug and WhatsApp
    test('should read the own access with member and club', () async {
      final fake = _FakeSupabase(
        answer: const [
          {
            'id': 'a1',
            'club_id': 'club-modelo',
            'club_name': 'Lions Clube Modelo',
            'club_slug': 'modelo',
            'member_id': 'm1',
            'member_name': 'João Silva',
            'whatsapp': '69999990001',
            'created_at': '2026-12-03T23:00:00.000Z',
          },
        ],
      );

      final access = await fake.dataSource.mine();

      expect(fake.urls.single.path, endsWith('/rpc/${MemberAccessRemoteDataSource.myAccessFunction}'));
      expect(fake.urls.single.path, endsWith('/rpc/my_member_access'));
      expect(
        access,
        MemberAccess(
          id: 'a1',
          clubId: 'club-modelo',
          memberId: 'm1',
          whatsApp: '69999990001',
          createdAt: DateTime.utc(2026, 12, 3, 23),
          clubName: 'Lions Clube Modelo',
          clubSlug: 'modelo',
          memberName: 'João Silva',
        ),
      );
    });

    // REQ-019: the own access brings the clock of the Club
    test('should read the club time zone', () async {
      final fake = _FakeSupabase(
        answer: const [
          {
            'id': 'a1',
            'club_id': 'club-modelo',
            'member_id': 'm1',
            'whatsapp': '69999990001',
            'created_at': '2026-12-03T23:00:00.000Z',
            'club_time_zone': 'America/Porto_Velho',
          },
        ],
      );

      final access = await fake.dataSource.mine();

      expect(access?.timeZone, ClubTimeZone.portoVelho);
    });

    // REQ-001: a board account has no member access: the list comes empty and the result is null
    test('should return null when the account has no member access', () async {
      expect(await _FakeSupabase().dataSource.mine(), isNull);
    });

    // REQ-001: a server error while reading the own access becomes a typed exception
    test('should throw an AppException when the server fails', () async {
      final fake = _FakeSupabase(status: 500, answer: const {'code': 'XX000', 'message': 'internal error'});

      await expectLater(fake.dataSource.mine(), throwsA(isA<AppException>()));
    });
  });
}
