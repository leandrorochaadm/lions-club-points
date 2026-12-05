import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/activity_poll/data/datasources/poll_response_remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeSupabase {
  _FakeSupabase({this.result = 'answered', this.offline = false});

  final Object result;
  final bool offline;
  final List<(String, Uri, String)> calls = [];

  PollResponseRemoteDataSource get dataSource => PollResponseRemoteDataSource(
    SupabaseClient(
      'https://exemplo.supabase.co',
      'chave-de-teste',
      httpClient: MockClient((request) async {
        calls.add((request.method, request.url, request.body));
        if (offline) throw http.ClientException('Connection refused');
        return http.Response.bytes(
          utf8.encode(jsonEncode(result)),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
          request: request,
        );
      }),
    ),
  );
}

Future<PollAnswerError?> _answer(_FakeSupabase supabase, {DateTime? day}) => supabase.dataSource.answer(
  activityId: 'a1',
  choices: {day ?? DateTime(2026, 12, 20): PollChoice.going},
  guestCount: 2,
);

void main() {
  group('PollResponseRemoteDataSource.answer', () {
    // REQ-062: João answers "going" to the dinner of 12/20 and takes 2
    test('should send the days as dates and return null when answered', () async {
      final supabase = _FakeSupabase();

      final error = await _answer(supabase);

      expect(error, isNull);
      final (method, uri, body) = supabase.calls.single;
      expect(method, 'POST');
      expect(uri.path, '/rest/v1/rpc/answer_activity_poll');
      expect(jsonDecode(body), {
        'p_activity_id': 'a1',
        'p_choices': {'2026-12-20': 'going'},
        'p_guest_count': 2,
      });
    });

    // REQ-062: the day of the choice goes to the server without time of day
    test('should send only the date of the day', () async {
      final supabase = _FakeSupabase();

      await _answer(supabase, day: DateTime(2026, 12, 20, 23, 59));

      expect((jsonDecode(supabase.calls.single.$3) as Map)['p_choices'], {'2026-12-20': 'going'});
    });

    // REQ-062: "not going" is sent as not_going
    test('should send not going', () async {
      final supabase = _FakeSupabase();

      await supabase.dataSource.answer(
        activityId: 'a1',
        choices: {DateTime(2026, 12, 20): PollChoice.notGoing},
        guestCount: 0,
      );

      expect((jsonDecode(supabase.calls.single.$3) as Map)['p_choices'], {'2026-12-20': 'not_going'});
    });

    // REQ-062: sending without choosing is refused
    test('should map choice_missing to PollAnswerError.choiceMissing', () async {
      expect(await _answer(_FakeSupabase(result: 'choice_missing')), PollAnswerError.choiceMissing);
    });

    // REQ-062: "going" without the number of guests is refused
    test('should map guest_count_missing to PollAnswerError.guestCountMissing', () async {
      expect(await _answer(_FakeSupabase(result: 'guest_count_missing')), PollAnswerError.guestCountMissing);
    });

    // REQ-062: an activity without a poll cannot be answered
    test('should map poll_not_found to PollAnswerError.pollNotFound', () async {
      expect(await _answer(_FakeSupabase(result: 'poll_not_found')), PollAnswerError.pollNotFound);
    });

    // REQ-063: the server refuses an answer after the deadline
    test('should read poll_closed as pollClosed', () async {
      expect(await _answer(_FakeSupabase(result: 'poll_closed')), PollAnswerError.pollClosed);
    });

    // REQ-066: the server refuses an answer to a canceled activity
    test('should read activity_canceled as activityCanceled', () async {
      expect(await _answer(_FakeSupabase(result: 'activity_canceled')), PollAnswerError.activityCanceled);
    });

    // REQ-062: an unknown result of the server is not taken as saved
    test('should throw when the result is unknown', () async {
      await expectLater(_answer(_FakeSupabase(result: 'something_else')), throwsA(isA<AppException>()));
    });

    // REQ-062: without internet the answer is not saved
    test('should throw a mapped exception when offline', () async {
      await expectLater(_answer(_FakeSupabase(offline: true)), throwsA(isA<NetworkException>()));
    });
  });

  group('PollResponseRemoteDataSource.mine', () {
    // REQ-062: my saved answer of the dinner is "going" with 2 guests
    test('should read my response with day keys as local dates', () async {
      final supabase = _FakeSupabase(
        result: [
          {
            'member_id': 'm1',
            'guest_count': 2,
            'choices': {'2026-12-20': 'going'},
          },
        ],
      );

      final response = await supabase.dataSource.mine('a1');

      final (method, uri, body) = supabase.calls.single;
      expect(method, 'POST');
      expect(uri.path, '/rest/v1/rpc/my_poll_response');
      expect(jsonDecode(body), {'p_activity_id': 'a1'});
      expect(
        response,
        PollResponse(memberId: 'm1', choices: {DateTime(2026, 12, 20): PollChoice.going}, guestCount: 2),
      );
    });

    // REQ-062: a member who has not answered has no response
    test('should return null when there is no response', () async {
      expect(await _FakeSupabase(result: const <Object>[]).dataSource.mine('a1'), isNull);
    });

    // REQ-062: without internet the answer is not read
    test('should fail to read my response offline', () async {
      await expectLater(_FakeSupabase(offline: true).dataSource.mine('a1'), throwsA(isA<NetworkException>()));
    });
  });
}
