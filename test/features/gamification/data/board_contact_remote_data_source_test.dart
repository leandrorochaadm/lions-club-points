import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/gamification/data/datasources/board_contact_remote_data_source.dart';
import 'package:lions_club_points/features/gamification/domain/entities/board_contact.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeSupabase {
  _FakeSupabase({this.answer = const <Object>[], this.offline = false});

  final Object answer;
  final bool offline;
  final List<(String, Uri)> calls = [];

  SupabaseClient get client => SupabaseClient(
    'https://exemplo.supabase.co',
    'chave-de-teste',
    httpClient: MockClient((request) async {
      calls.add((request.method, request.url));
      if (offline) throw http.ClientException('Connection refused');
      return http.Response.bytes(
        utf8.encode(jsonEncode(answer)),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
        request: request,
      );
    }),
  );
}

Map<String, dynamic> _row(String memberId, String fullName, String role, String whatsApp) => {
  'member_id': memberId,
  'full_name': fullName,
  'role': role,
  'whatsapp': whatsApp,
};

void main() {
  group('BoardContactRemoteDataSource', () {
    // REQ-087: João, of the same club, taps "Falar com a Diretoria": 2 WhatsApp, of the president and of the secretary
    test('should read the president and the secretary through the board contacts function', () async {
      final supabase = _FakeSupabase(
        answer: [
          _row('pedro', 'Pedro Lima', 'president', '69955594001'),
          _row('marta', 'Marta Costa', 'secretary', '69955594002'),
        ],
      );

      final contacts = await BoardContactRemoteDataSource(supabase.client).ofMyClub();

      expect(contacts, const [
        BoardContact(memberId: 'pedro', fullName: 'Pedro Lima', role: ClubRole.president, whatsApp: '69955594001'),
        BoardContact(memberId: 'marta', fullName: 'Marta Costa', role: ClubRole.secretary, whatsApp: '69955594002'),
      ]);
      final (method, uri) = supabase.calls.single;
      expect(method, 'POST');
      expect(uri.path, '/rest/v1/rpc/club_board_contacts');
      expect(BoardContactRemoteDataSource.boardContactsFunction, 'club_board_contacts');
    });

    // REQ-087: a member of another club: 0 WhatsApp of the board of João's club
    test('should return an empty list when the function returns no rows', () async {
      expect(await BoardContactRemoteDataSource(_FakeSupabase().client).ofMyClub(), isEmpty);
    });

    // REQ-087: without connection the list fails instead of showing no board
    test('should fail with NetworkException when offline', () async {
      final dataSource = BoardContactRemoteDataSource(_FakeSupabase(offline: true).client);

      await expectLater(dataSource.ofMyClub(), throwsA(isA<NetworkException>()));
    });
  });
}
