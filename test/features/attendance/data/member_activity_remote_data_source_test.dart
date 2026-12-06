import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/attendance/data/datasources/member_activity_remote_data_source.dart';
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

Map<String, dynamic> _row(String id, String name, String date) => {
  'id': id,
  'name': name,
  'type_name': 'Reunião',
  'date': date,
  'end_date': null,
  'points': 10,
  'canceled_at': null,
};

void main() {
  group('MemberActivityRemoteDataSource', () {
    // REQ-018: the board registers the "Reunião de 5 de agosto" on 08/05: 1 Activity in João's list on 08/05
    test('should read the activities through the member function', () async {
      final supabase = _FakeSupabase(answer: [_row('act-1', 'Reunião de 5 de agosto', '2026-08-05')]);

      final activities = await MemberActivityRemoteDataSource(supabase.client).list();

      expect(activities, hasLength(1));
      expect(activities.single.activity.name, 'Reunião de 5 de agosto');
      expect(activities.single.activity.startDate, DateTime(2026, 8, 5));
      final (method, uri) = supabase.calls.single;
      expect(method, 'POST');
      expect(uri.path, '/rest/v1/rpc/member_activities');
      expect(MemberActivityRemoteDataSource.listFunction, 'member_activities');
    });

    // REQ-052: on 12/02 the dinner of 12/20 with a poll comes with its poll; a meeting without a poll comes without it
    test('should read the poll of the activity', () async {
      final supabase = _FakeSupabase(
        answer: [
          {
            ..._row('act-2', 'Jantar de confraternização', '2026-12-20'),
            'poll_id': 'poll-1',
            'poll_deadline': '2026-12-19T21:00:00+00:00',
          },
          {..._row('act-1', 'Reunião de 2 de dezembro', '2026-12-02'), 'poll_id': null, 'poll_deadline': null},
        ],
      );

      final activities = await MemberActivityRemoteDataSource(supabase.client).list();

      expect(activities.map((item) => item.poll), [
        ActivityPoll(id: 'poll-1', activityId: 'act-2', deadline: DateTime.utc(2026, 12, 19, 21)),
        null,
      ]);
    });

    // REQ-090: the function says which polls the signed-in member already answered
    test('should read poll_answered of each activity', () async {
      Map<String, dynamic> withPoll(String id, {required bool answered}) => {
        ..._row(id, 'Jantar de confraternização', '2026-12-20'),
        'poll_id': 'poll-$id',
        'poll_deadline': '2026-12-19T21:00:00+00:00',
        'poll_answered': answered,
      };
      final supabase = _FakeSupabase(answer: [withPoll('act-1', answered: true), withPoll('act-2', answered: false)]);

      final activities = await MemberActivityRemoteDataSource(supabase.client).list();

      expect(activities.map((item) => item.pollAnswered), [true, false]);
    });

    // REQ-086: the attendance of João in the activity brings the instant it was marked, read as UTC
    test('should read created_at of each attendance of the member', () async {
      final supabase = _FakeSupabase(
        answer: [
          {
            ..._row('act-1', 'Reunião ordinária', '2026-08-05'),
            'attendances': [
              {
                'id': 'att-1',
                'activity_id': 'act-1',
                'member_id': 'mem-joao',
                'day': '2026-08-05',
                'status': 'pending',
                'created_at': '2026-08-05T15:00:00+00:00',
              },
            ],
          },
        ],
      );

      final activities = await MemberActivityRemoteDataSource(supabase.client).list();

      final attendance = activities.single.attendances.single;
      expect(attendance.createdAt, DateTime.utc(2026, 8, 5, 15));
      expect(attendance.createdAt!.isUtc, isTrue);
    });

    // REQ-018: the member's list keeps the newest activity first, as the database answers
    test('should keep the order returned by the database', () async {
      final supabase = _FakeSupabase(
        answer: [
          _row('act-2', 'Reunião de 12 de agosto', '2026-08-12'),
          _row('act-1', 'Reunião de 5 de agosto', '2026-08-05'),
        ],
      );

      final activities = await MemberActivityRemoteDataSource(supabase.client).list();

      expect(activities.map((item) => item.activity.id), ['act-2', 'act-1']);
    });

    // REQ-018: an activity of another club on 08/05: 0 of its activities in João's list
    test('should return an empty list when the function returns no rows', () async {
      expect(await MemberActivityRemoteDataSource(_FakeSupabase().client).list(), isEmpty);
    });

    // REQ-018: without connection the member's list fails instead of looking empty
    test('should fail with NetworkFailure when offline', () async {
      final dataSource = MemberActivityRemoteDataSource(_FakeSupabase(offline: true).client);

      await expectLater(dataSource.list(), throwsA(isA<NetworkException>()));
    });
  });
}
