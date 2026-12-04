import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/attendance/data/datasources/attendance_approval_remote_data_source.dart';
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

Map<String, dynamic> _row(String id, {bool withMember = true, bool withActivity = true}) => {
  'id': id,
  'activity_id': 'act-1',
  'member_id': 'mem-1',
  'day': '2026-08-05',
  'status': 'pending',
  'member': withMember
      ? {'id': 'mem-1', 'club_id': 'club-a', 'first_name': 'João', 'last_name': 'Silva', 'active': true}
      : null,
  'activity': withActivity
      ? {
          'id': 'act-1',
          'club_id': 'club-a',
          'activity_type_id': 'type-1',
          'name': 'Reunião de 5 de agosto',
          'date': '2026-08-05',
          'end_date': null,
          'points': 10,
          'canceled_at': null,
          'activity_type': {'name': 'Reunião'},
        }
      : null,
};

void main() {
  group('AttendanceApprovalRemoteDataSource', () {
    // REQ-034: the board reads the pending attendances of the club with the member and the activity
    test('should read pending attendances with member and activity', () async {
      final supabase = _FakeSupabase(answer: [_row('att-1')]);

      final pending = await AttendanceApprovalRemoteDataSource(supabase.client).pending();

      expect(pending.single.attendance.id, 'att-1');
      expect(pending.single.member.fullName, 'João Silva');
      expect(pending.single.activity.name, 'Reunião de 5 de agosto');
      final (method, uri) = supabase.calls.single;
      expect(method, 'GET');
      expect(uri.path, '/rest/v1/attendance');
      expect(AttendanceApprovalRemoteDataSource.table, 'attendance');
      expect(AttendanceApprovalRemoteDataSource.statusColumn, 'status');
      expect(
        uri.queryParameters['select'],
        AttendanceApprovalRemoteDataSource.pendingColumns.replaceAll(RegExp(r'\s'), ''),
      );
      expect(
        AttendanceApprovalRemoteDataSource.pendingColumns,
        'id, activity_id, member_id, day, status, member:member_id(id, club_id, first_name, last_name, active), '
        'activity:activity_id(id, club_id, activity_type_id, name, date, end_date, points, canceled_at, '
        'activity_type:activity_type_id(name))',
      );
      expect(uri.queryParameters['status'], 'eq.pending');
      expect(uri.queryParameters, isNot(contains('club_id')));
    });

    // REQ-034: a row without its activity cannot be grouped
    test('should skip a row without its activity', () async {
      final supabase = _FakeSupabase(answer: [_row('att-1', withActivity: false), _row('att-2')]);

      final pending = await AttendanceApprovalRemoteDataSource(supabase.client).pending();

      expect(pending.map((item) => item.attendance.id), ['att-2']);
    });

    // REQ-034: a row without its member cannot be listed
    test('should skip a row without its member', () async {
      final supabase = _FakeSupabase(answer: [_row('att-1', withMember: false), _row('att-2')]);

      final pending = await AttendanceApprovalRemoteDataSource(supabase.client).pending();

      expect(pending.map((item) => item.attendance.id), ['att-2']);
    });

    // REQ-034: without connection the reading fails instead of looking like nothing is pending
    test('should fail with NetworkFailure when offline', () async {
      final dataSource = AttendanceApprovalRemoteDataSource(_FakeSupabase(offline: true).client);

      await expectLater(dataSource.pending(), throwsA(isA<NetworkException>()));
    });
  });
}
