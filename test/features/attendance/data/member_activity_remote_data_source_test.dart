import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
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
