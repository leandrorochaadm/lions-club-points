import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/activity_poll/data/datasources/poll_result_remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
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

  group('PollResultRemoteDataSource.mark', () {
    Future<PollAnswerError?> markCarlos(_FakeSupabase supabase, {DateTime? day}) => supabase.dataSource.mark(
      activityId: 'a1',
      memberId: 'carlos',
      choices: {day ?? DateTime(2026, 12, 20): PollChoice.going},
      guestCount: 0,
    );

    // REQ-069: the board marks "Vou" for Antônio, without a guest: the member, the days as dates and the number go to
    // the server
    test('should send the member, the days as dates and the guests, and return null when marked', () async {
      final supabase = _FakeSupabase(result: 'marked');

      final error = await supabase.dataSource.mark(
        activityId: 'a1',
        memberId: 'antonio',
        choices: {DateTime(2026, 12, 20): PollChoice.going},
        guestCount: 0,
      );

      expect(error, isNull);
      final (method, uri, body) = supabase.calls.single;
      expect(method, 'POST');
      expect(uri.path, '/rest/v1/rpc/mark_poll_response');
      expect(jsonDecode(body), {
        'p_activity_id': 'a1',
        'p_member_id': 'antonio',
        'p_choices': {'2026-12-20': 'going'},
        'p_guest_count': 0,
      });
    });

    // REQ-069: the board calls Carlos and marks "Não vou": sent as not_going
    test('should send not going', () async {
      final supabase = _FakeSupabase(result: 'marked');

      await supabase.dataSource.mark(
        activityId: 'a1',
        memberId: 'carlos',
        choices: {DateTime(2026, 12, 20): PollChoice.notGoing},
        guestCount: 0,
      );

      final body = jsonDecode(supabase.calls.single.$3) as Map;
      expect(body['p_member_id'], 'carlos');
      expect(body['p_choices'], {'2026-12-20': 'not_going'});
    });

    // REQ-069: the president answers "Vou" and takes 1: the 1 guest goes to the server
    test('should send the guests of the president', () async {
      final supabase = _FakeSupabase(result: 'marked');

      await supabase.dataSource.mark(
        activityId: 'a1',
        memberId: 'pedro',
        choices: {DateTime(2026, 12, 20): PollChoice.going},
        guestCount: 1,
      );

      final body = jsonDecode(supabase.calls.single.$3) as Map;
      expect(body['p_member_id'], 'pedro');
      expect(body['p_guest_count'], 1);
    });

    // REQ-069: the day of the choice goes to the server without time of day
    test('should send only the date of the day', () async {
      final supabase = _FakeSupabase(result: 'marked');

      await markCarlos(supabase, day: DateTime(2026, 12, 20, 23, 59));

      expect((jsonDecode(supabase.calls.single.$3) as Map)['p_choices'], {'2026-12-20': 'going'});
    });

    // REQ-069: the function and its parameters keep their names
    test('should name the mark function and its parameters', () {
      expect(PollResultRemoteDataSource.markFunction, 'mark_poll_response');
      expect(PollResultRemoteDataSource.memberIdParam, 'p_member_id');
      expect(PollResultRemoteDataSource.choicesParam, 'p_choices');
      expect(PollResultRemoteDataSource.guestCountParam, 'p_guest_count');
      expect(PollResultRemoteDataSource.markedResult, 'marked');
    });

    // REQ-069: the server refuses a mark without a choice
    test('should read choice_missing as choiceMissing', () async {
      expect(await markCarlos(_FakeSupabase(result: 'choice_missing')), PollAnswerError.choiceMissing);
    });

    // REQ-069: the server refuses "Vou" without the number of guests
    test('should read guest_count_missing as guestCountMissing', () async {
      expect(await markCarlos(_FakeSupabase(result: 'guest_count_missing')), PollAnswerError.guestCountMissing);
    });

    // REQ-069: an activity without a poll cannot be marked
    test('should read poll_not_found as pollNotFound', () async {
      expect(await markCarlos(_FakeSupabase(result: 'poll_not_found')), PollAnswerError.pollNotFound);
    });

    // REQ-066: the server refuses a mark on a canceled activity
    test('should read activity_canceled as activityCanceled', () async {
      expect(await markCarlos(_FakeSupabase(result: 'activity_canceled')), PollAnswerError.activityCanceled);
    });

    // REQ-069: an unknown result of the server is not taken as saved
    test('should throw when the result is unknown', () async {
      await expectLater(markCarlos(_FakeSupabase(result: 'something_else')), throwsA(isA<AppException>()));
    });

    // REQ-069: a member, or the board of another club, is refused by the server
    test('should throw PermissionDeniedException when the server refuses the mark', () async {
      final supabase = _FakeSupabase(
        status: 403,
        result: {'code': '42501', 'message': 'permission denied', 'details': null, 'hint': null},
      );

      await expectLater(markCarlos(supabase), throwsA(isA<PermissionDeniedException>()));
    });

    // REQ-069: without internet the mark is not saved
    test('should throw a mapped exception when offline', () async {
      await expectLater(markCarlos(_FakeSupabase(offline: true)), throwsA(isA<NetworkException>()));
    });
  });
}
