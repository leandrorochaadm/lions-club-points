import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/attendance/data/datasources/member_attendance_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_undo_error.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeSupabase {
  _FakeSupabase({this.answer = 'marked', this.offline = false});

  final Object answer;
  final bool offline;
  final List<(String, Uri, String)> calls = [];

  MemberAttendanceRemoteDataSource get dataSource => MemberAttendanceRemoteDataSource(
    SupabaseClient(
      'https://exemplo.supabase.co',
      'chave-de-teste',
      httpClient: MockClient((request) async {
        calls.add((request.method, request.url, request.body));
        if (offline) throw http.ClientException('Connection refused');
        return http.Response.bytes(
          utf8.encode(jsonEncode(answer)),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
          request: request,
        );
      }),
    ),
  );
}

void main() {
  group('MemberAttendanceRemoteDataSource', () {
    Future<AttendanceMarkError?> mark(_FakeSupabase supabase, {DateTime? day}) =>
        supabase.dataSource.mark(activityId: 'act-1', day: day ?? DateTime(2026, 8, 5));

    // REQ-022: João marks the meeting of 08/05 worth 10 points: 1 pending attendance, 0 points in the ranking
    test('should call the member function with the activity and the day and return null when marked', () async {
      final supabase = _FakeSupabase();

      final error = await mark(supabase);

      expect(error, isNull);
      final (method, uri, body) = supabase.calls.single;
      expect(method, 'POST');
      expect(uri.path, '/rest/v1/rpc/mark_my_attendance');
      expect(jsonDecode(body), {'p_activity_id': 'act-1', 'p_day': '2026-08-05'});
    });

    // REQ-022: the day goes to the server without time or time zone
    test('should send only the date of the day', () async {
      final supabase = _FakeSupabase();

      await mark(supabase, day: DateTime(2026, 8, 5, 23, 59));

      expect(jsonDecode(supabase.calls.single.$3), containsPair('p_day', '2026-08-05'));
    });

    // REQ-022: an activity outside the member's club is refused
    test('should map activity_not_found to the error', () async {
      expect(await mark(_FakeSupabase(answer: 'activity_not_found')), AttendanceMarkError.activityNotFound);
    });

    // REQ-019: the server refuses a day that has not come on the club clock
    test('should map not_open_yet to the error', () async {
      expect(await mark(_FakeSupabase(answer: 'not_open_yet')), AttendanceMarkError.notOpenYet);
    });

    // REQ-021: the server refuses a day outside the activity
    test('should map not_activity_day to the error', () async {
      expect(await mark(_FakeSupabase(answer: 'not_activity_day')), AttendanceMarkError.notActivityDay);
    });

    // REQ-024: the server refuses a day that already has an attendance of the member
    test('should map already_marked to the error', () async {
      expect(await mark(_FakeSupabase(answer: 'already_marked')), AttendanceMarkError.alreadyMarked);
    });

    // REQ-025: the server refuses a day whose attendance was rejected
    test('should map rejected to the error', () async {
      expect(await mark(_FakeSupabase(answer: 'rejected')), AttendanceMarkError.rejected);
    });

    // REQ-022: an unknown answer is a failure, never a saved attendance
    test('should fail when the function returns an unknown result', () async {
      await expectLater(mark(_FakeSupabase(answer: 'something_else')), throwsA(isA<UnexpectedException>()));
    });

    // REQ-022: without connection the mark fails instead of looking saved
    test('should fail with NetworkException when offline', () async {
      await expectLater(mark(_FakeSupabase(offline: true)), throwsA(isA<NetworkException>()));
    });

    Future<AttendanceUndoError?> undo(_FakeSupabase supabase) => supabase.dataSource.undo('att-a1');

    // REQ-023: João marks the 12/08 meeting by mistake and undoes it: 0 attendances on 12/08
    test('undo should call undo_my_attendance with p_attendance_id', () async {
      final supabase = _FakeSupabase(answer: 'undone');

      final error = await undo(supabase);

      expect(error, isNull);
      final (method, uri, body) = supabase.calls.single;
      expect(method, 'POST');
      expect(uri.path, '/rest/v1/rpc/undo_my_attendance');
      expect(jsonDecode(body), {'p_attendance_id': 'att-a1'});
    });

    // REQ-023: an attendance that is no longer pending is refused by the server
    test('undo should read not_pending', () async {
      expect(await undo(_FakeSupabase(answer: 'not_pending')), AttendanceUndoError.notPending);
    });

    // REQ-023: an unknown answer is a failure, never an undone attendance
    test('undo should fail when the function returns an unknown result', () async {
      await expectLater(undo(_FakeSupabase(answer: 'something_else')), throwsA(isA<UnexpectedException>()));
    });

    // REQ-023: without connection the undo fails instead of looking done
    test('undo should fail with NetworkException when offline', () async {
      await expectLater(undo(_FakeSupabase(offline: true)), throwsA(isA<NetworkException>()));
    });

    Map<String, dynamic> row(String id, String day, {String status = 'approved'}) => {
      'id': id,
      'activity_id': 'act-$id',
      'member_id': 'mem-1',
      'activity_name': 'Reunião $id',
      'day': day,
      'status': status,
      'points': 10,
    };

    // REQ-027: João's list is read page by page from the server
    test('should call my_attendances with limit and offset', () async {
      final supabase = _FakeSupabase(answer: <Object>[]);

      await supabase.dataSource.listMine(limit: 21, offset: 20);

      final (method, uri, body) = supabase.calls.single;
      expect(method, 'POST');
      expect(uri.path, '/rest/v1/rpc/my_attendances');
      expect(jsonDecode(body), {'p_limit': 21, 'p_offset': 20});
    });

    // REQ-027: the attendances come from the newest to the oldest, as the server sorted them
    test('listMine should convert the rows keeping their order', () async {
      final supabase = _FakeSupabase(
        answer: [
          row('att-2', '2026-08-12', status: 'pending'),
          row('att-1', '2026-08-05'),
        ],
      );

      final attendances = await supabase.dataSource.listMine(limit: 21, offset: 0);

      expect(attendances, [
        Attendance(
          id: 'att-2',
          activityId: 'act-att-2',
          memberId: 'mem-1',
          day: DateTime(2026, 8, 12),
          status: AttendanceStatus.pending,
          activityName: 'Reunião att-2',
          points: 10,
        ),
        Attendance(
          id: 'att-1',
          activityId: 'act-att-1',
          memberId: 'mem-1',
          day: DateTime(2026, 8, 5),
          status: AttendanceStatus.approved,
          activityName: 'Reunião att-1',
          points: 10,
        ),
      ]);
    });

    // REQ-086: each row of my_attendances brings the instant the attendance was marked, read as UTC
    test('listMine should read created_at of each attendance', () async {
      final supabase = _FakeSupabase(
        answer: [
          {...row('att-1', '2026-08-05', status: 'pending'), 'created_at': '2026-08-05T15:00:00+00:00'},
        ],
      );

      final attendances = await supabase.dataSource.listMine(limit: 21, offset: 0);

      expect(attendances.single.createdAt, DateTime.utc(2026, 8, 5, 15));
      expect(attendances.single.createdAt!.isUtc, isTrue);
    });

    // REQ-027: a new member has no attendances
    test('listMine should return an empty list when there are no rows', () async {
      expect(await _FakeSupabase(answer: <Object>[]).dataSource.listMine(limit: 21, offset: 0), isEmpty);
    });

    // REQ-027: without connection the read fails instead of looking empty
    test('listMine should fail with NetworkException when offline', () async {
      await expectLater(
        _FakeSupabase(offline: true).dataSource.listMine(limit: 21, offset: 0),
        throwsA(isA<NetworkException>()),
      );
    });
  });
}
