import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/activity_poll/data/datasources/poll_result_remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeSupabase {
  _FakeSupabase({this.result = const <Object>[], this.status = 200, this.offline = false});

  final Object result;
  final int status;
  final bool offline;
  final List<(String, Uri, String)> calls = [];

  PollResultRemoteDataSource get dataSource => PollResultRemoteDataSource(
    SupabaseClient(
      'https://exemplo.supabase.co',
      'chave-de-teste',
      httpClient: MockClient((request) async {
        calls.add((request.method, request.url, request.body));
        if (offline) throw http.ClientException('Connection refused');
        return http.Response.bytes(
          utf8.encode(jsonEncode(result)),
          status,
          headers: {'content-type': 'application/json; charset=utf-8'},
          request: request,
        );
      }),
    ),
  );
}

void main() {
  group('PollResultRemoteDataSource.ofActivity', () {
    // REQ-067: dinner of 12/20 with João "going" and 2 guests and Maria "not going": 1 row per active member, with
    // the choices and the number
    test('should read one entry per active member of the club', () async {
      final supabase = _FakeSupabase(
        result: [
          {
            'member_id': 'joao',
            'full_name': 'João Silva',
            'guest_count': 2,
            'choices': {'2026-12-20': 'going'},
          },
          {
            'member_id': 'maria',
            'full_name': 'Maria Souza',
            'guest_count': 0,
            'choices': {'2026-12-20': 'not_going'},
          },
          {'member_id': 'carlos', 'full_name': 'Carlos Menezes', 'guest_count': null, 'choices': null},
        ],
      );

      final entries = await supabase.dataSource.ofActivity('a1');

      final (method, uri, body) = supabase.calls.single;
      expect(method, 'POST');
      expect(uri.path, '/rest/v1/rpc/activity_poll_result');
      expect(jsonDecode(body), {'p_activity_id': 'a1'});
      expect(entries, [
        PollResultEntry(
          memberId: 'joao',
          fullName: 'João Silva',
          response: PollResponse(memberId: 'joao', choices: {DateTime(2026, 12, 20): PollChoice.going}, guestCount: 2),
        ),
        PollResultEntry(
          memberId: 'maria',
          fullName: 'Maria Souza',
          response: PollResponse(
            memberId: 'maria',
            choices: {DateTime(2026, 12, 20): PollChoice.notGoing},
            guestCount: 0,
          ),
        ),
        const PollResultEntry(memberId: 'carlos', fullName: 'Carlos Menezes', response: null),
      ]);
    });

    // REQ-068: Carlos without an answer with Access (69) 99999-0004, and Antônio without Access: 1 entry with the
    // WhatsApp and 1 entry without
    test('should read the WhatsApp of the Access of each member, null without Access', () async {
      final supabase = _FakeSupabase(
        result: [
          {
            'member_id': 'antonio',
            'full_name': 'Antônio Ribeiro',
            'guest_count': null,
            'choices': null,
            'whatsapp': null,
          },
          {
            'member_id': 'carlos',
            'full_name': 'Carlos Menezes',
            'guest_count': null,
            'choices': null,
            'whatsapp': '69999990004',
          },
        ],
      );

      final entries = await supabase.dataSource.ofActivity('a1');

      expect(entries, const [
        PollResultEntry(memberId: 'antonio', fullName: 'Antônio Ribeiro', response: null),
        PollResultEntry(memberId: 'carlos', fullName: 'Carlos Menezes', response: null, whatsApp: '69999990004'),
      ]);
    });

    // REQ-067: the function and its parameter keep their names
    test('should name the function and its parameter', () {
      expect(PollResultRemoteDataSource.resultFunction, 'activity_poll_result');
      expect(PollResultRemoteDataSource.activityIdParam, 'p_activity_id');
    });

    // REQ-067: a club without members answers an empty list
    test('should return an empty list when there are no rows', () async {
      expect(await _FakeSupabase().dataSource.ofActivity('a1'), isEmpty);
    });

    // REQ-067: a member or the board of another club is refused by the server
    test('should throw PermissionDeniedException when the server refuses', () async {
      final supabase = _FakeSupabase(
        status: 403,
        result: {'code': '42501', 'message': 'permission denied', 'details': null, 'hint': null},
      );

      await expectLater(supabase.dataSource.ofActivity('a1'), throwsA(isA<PermissionDeniedException>()));
    });

    // REQ-067: an unknown choice from the server is not shown as an answer
    test('should throw when a choice is unknown', () async {
      final supabase = _FakeSupabase(
        result: [
          {
            'member_id': 'joao',
            'full_name': 'João Silva',
            'guest_count': 2,
            'choices': {'2026-12-20': 'maybe'},
          },
        ],
      );

      await expectLater(supabase.dataSource.ofActivity('a1'), throwsA(isA<AppException>()));
    });

    // REQ-067: without internet the result is not read
    test('should throw a mapped exception when offline', () async {
      await expectLater(_FakeSupabase(offline: true).dataSource.ofActivity('a1'), throwsA(isA<NetworkException>()));
    });
  });
}
