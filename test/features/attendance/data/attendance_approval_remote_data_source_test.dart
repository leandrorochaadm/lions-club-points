import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/attendance/data/datasources/attendance_approval_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeSupabase {
  _FakeSupabase({this.answer = const <Object>[], this.offline = false});

  final Object answer;
  final bool offline;
  final List<(String, Uri)> calls = [];
  final List<String> bodies = [];

  SupabaseClient get client => SupabaseClient(
    'https://exemplo.supabase.co',
    'chave-de-teste',
    httpClient: MockClient((request) async {
      calls.add((request.method, request.url));
      bodies.add(request.body);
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
  'created_at': '2026-08-05T15:00:00+00:00',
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
    // REQ-034, REQ-083: the board reads the pending attendances of the club with the member, the activity and the
    // instant each one was marked
    test('should read pending attendances with member and activity', () async {
      final supabase = _FakeSupabase(answer: [_row('att-1')]);

      final pending = await AttendanceApprovalRemoteDataSource(supabase.client).pending();

      expect(pending.single.attendance.id, 'att-1');
      expect(pending.single.member.fullName, 'João Silva');
      expect(pending.single.activity.name, 'Reunião de 5 de agosto');
      // REQ-083: the instant of the marking feeds "A mais antiga espera há N dias".
      expect(pending.single.attendance.createdAt, DateTime.utc(2026, 8, 5, 15));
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
        'id, activity_id, member_id, day, status, created_at, '
        'member:member_id(id, club_id, first_name, last_name, active), '
        'activity:activity_id(id, club_id, activity_type_id, name, date, end_date, points, canceled_at, '
        'activity_type:activity_type_id(name))',
      );
      expect(uri.queryParameters['status'], 'eq.pending');
      expect(uri.queryParameters, isNot(contains('club_id')));
    });

    // REQ-054: the pending attendances of a canceled activity are not asked for
    test('should ask only for attendances of activities not canceled', () async {
      final supabase = _FakeSupabase(answer: [_row('att-1')]);

      await AttendanceApprovalRemoteDataSource(supabase.client).pending();

      final (method, uri) = supabase.calls.single;
      expect(method, 'GET');
      expect(uri.path, '/rest/v1/attendance');
      expect(AttendanceApprovalRemoteDataSource.activityCanceledAtFilter, 'activity.canceled_at');
      expect(uri.queryParameters['activity.canceled_at'], 'is.null');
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
    // REQ-035: the board approves only João's attendance: 1 approved
    test('should approve only the attendance with the id when it is still pending', () async {
      final supabase = _FakeSupabase(
        answer: [
          {'id': 'att-joao'},
        ],
      );

      final error = await AttendanceApprovalRemoteDataSource(supabase.client).approve('att-joao');

      expect(error, isNull);
      final (method, uri) = supabase.calls.single;
      expect(method, 'PATCH');
      expect(uri.path, '/rest/v1/attendance');
      expect(jsonDecode(supabase.bodies.single), {'status': 'approved'});
      expect(AttendanceApprovalRemoteDataSource.idColumn, 'id');
      expect(uri.queryParameters['id'], 'eq.att-joao');
      expect(uri.queryParameters['status'], 'in.(pending,rejected)');
      expect(uri.queryParameters['select'], 'id');
      expect(uri.queryParameters, isNot(contains('club_id')));
    });

    // REQ-046: João appears in the photo of 05/08 and the board changes from "recusada" to "aprovada": 1 approved
    // attendance, 10 points in the ranking
    test('should approve a rejected attendance by id', () async {
      final supabase = _FakeSupabase(
        answer: [
          {'id': 'att-joao'},
        ],
      );

      final error = await AttendanceApprovalRemoteDataSource(supabase.client).approve('att-joao');

      expect(error, isNull);
      expect(AttendanceApprovalRemoteDataSource.approvableStatuses, ['pending', 'rejected']);
      final (method, uri) = supabase.calls.single;
      expect(method, 'PATCH');
      expect(uri.path, '/rest/v1/attendance');
      expect(jsonDecode(supabase.bodies.single), {'status': 'approved'});
      expect(uri.queryParameters['id'], 'eq.att-joao');
      expect(uri.queryParameters['status'], 'in.(pending,rejected)');
    });

    // REQ-035: 25 pending of the 05/08 meeting and the board taps "Aprovar todas": 25 approved, 0 pending of 05/08
    test('should approve only pending attendances of the activity', () async {
      final supabase = _FakeSupabase(
        answer: [
          for (var i = 0; i < 25; i++) {'id': 'att-$i'},
        ],
      );

      await AttendanceApprovalRemoteDataSource(supabase.client).approveAllOf('act-meeting');

      final (method, uri) = supabase.calls.single;
      expect(method, 'PATCH');
      expect(uri.path, '/rest/v1/attendance');
      expect(jsonDecode(supabase.bodies.single), {'status': 'approved'});
      expect(AttendanceApprovalRemoteDataSource.activityIdColumn, 'activity_id');
      expect(uri.queryParameters['activity_id'], 'eq.act-meeting');
      expect(uri.queryParameters['status'], 'eq.pending');
      expect(uri.queryParameters, isNot(contains('id')));
      expect(uri.queryParameters, isNot(contains('club_id')));
    });

    // REQ-035: the attendance was already decided: no row changes
    test('should answer notPending when no row changes', () async {
      final dataSource = AttendanceApprovalRemoteDataSource(_FakeSupabase().client);

      expect(await dataSource.approve('att-joao'), AttendanceApprovalError.notPending);
    });

    // REQ-035: approving all when nothing is left pending is not an error
    test('should not fail when approving all changes no row', () async {
      final dataSource = AttendanceApprovalRemoteDataSource(_FakeSupabase().client);

      await expectLater(dataSource.approveAllOf('act-meeting'), completes);
    });

    // REQ-035: without connection the approval fails instead of looking done
    test('should fail with NetworkFailure when approving offline', () async {
      final dataSource = AttendanceApprovalRemoteDataSource(_FakeSupabase(offline: true).client);

      await expectLater(dataSource.approve('att-joao'), throwsA(isA<NetworkException>()));
      await expectLater(dataSource.approveAllOf('act-meeting'), throwsA(isA<NetworkException>()));
    });

    // REQ-036: the board rejects João's attendance of 05/08, worth 10 points: 0 points for it, "recusada" for João
    test('should reject only a pending attendance by id', () async {
      final supabase = _FakeSupabase(
        answer: [
          {'id': 'att-joao'},
        ],
      );

      final error = await AttendanceApprovalRemoteDataSource(supabase.client).reject('att-joao');

      expect(error, isNull);
      final (method, uri) = supabase.calls.single;
      expect(method, 'PATCH');
      expect(uri.path, '/rest/v1/attendance');
      expect(jsonDecode(supabase.bodies.single), {'status': 'rejected'});
      expect(uri.queryParameters['id'], 'eq.att-joao');
      expect(uri.queryParameters['status'], 'eq.pending');
      expect(uri.queryParameters['select'], 'id');
      expect(uri.queryParameters, isNot(contains('club_id')));
    });

    // REQ-036: the attendance was already decided: no row is rejected
    test('should answer notPending when no row is rejected', () async {
      final dataSource = AttendanceApprovalRemoteDataSource(_FakeSupabase().client);

      expect(await dataSource.reject('att-joao'), AttendanceApprovalError.notPending);
    });

    // REQ-036: without connection the rejection fails instead of looking done
    test('should fail with NetworkFailure when rejecting offline', () async {
      final dataSource = AttendanceApprovalRemoteDataSource(_FakeSupabase(offline: true).client);

      await expectLater(dataSource.reject('att-joao'), throwsA(isA<NetworkException>()));
    });

    // REQ-044: the attendance list of the 05/08 meeting reads the attendances of the start day with their status
    test('should read the start day attendances of an activity with their status', () async {
      Map<String, dynamic> row(String id, String day, String status, {bool withActivity = true}) => {
        'id': id,
        'activity_id': 'act-1',
        'member_id': 'mem-$id',
        'day': day,
        'status': status,
        'activity': withActivity ? {'date': '2026-08-05'} : null,
      };
      final supabase = _FakeSupabase(
        answer: [
          row('att-1', '2026-08-05', 'pending'),
          row('att-2', '2026-08-05', 'approved'),
          row('att-3', '2026-08-05', 'rejected'),
          row('att-4', '2026-08-06', 'pending'),
          row('att-5', '2026-08-05', 'pending', withActivity: false),
        ],
      );

      final attendances = await AttendanceApprovalRemoteDataSource(supabase.client).ofActivity('act-1');

      expect(attendances.map((item) => item.id), ['att-1', 'att-2', 'att-3']);
      expect(attendances.map((item) => item.status), [
        AttendanceStatus.pending,
        AttendanceStatus.approved,
        AttendanceStatus.rejected,
      ]);
      expect(attendances.first.memberId, 'mem-att-1');
      final (method, uri) = supabase.calls.single;
      expect(method, 'GET');
      expect(uri.path, '/rest/v1/attendance');
      expect(AttendanceApprovalRemoteDataSource.dayColumn, 'day');
      expect(
        AttendanceApprovalRemoteDataSource.activityAttendanceColumns,
        'id, activity_id, member_id, day, status, activity:activity_id(date)',
      );
      expect(
        uri.queryParameters['select'],
        AttendanceApprovalRemoteDataSource.activityAttendanceColumns.replaceAll(RegExp(r'\s'), ''),
      );
      expect(uri.queryParameters['activity_id'], 'eq.act-1');
      expect(uri.queryParameters, isNot(contains('status')));
      expect(uri.queryParameters, isNot(contains('club_id')));
    });
  });
}
