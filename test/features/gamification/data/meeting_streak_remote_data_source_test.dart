import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/gamification/data/datasources/meeting_streak_remote_data_source.dart';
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

Map<String, dynamic> _row(
  String id,
  String date, {
  String? endDate,
  String? canceledAt,
  List<Map<String, dynamic>> attendances = const [],
}) => {
  'id': id,
  'name': 'Reunião de $date',
  'type_name': 'Reunião ordinária',
  'date': date,
  'end_date': endDate,
  'points': 5,
  'canceled_at': canceledAt,
  'attendances': attendances,
};

Map<String, dynamic> _attendance(String id, String activityId, String day, String status) => {
  'id': id,
  'activity_id': activityId,
  'member_id': 'joao',
  'day': day,
  'status': status,
};

void main() {
  group('MeetingStreakRemoteDataSource', () {
    // REQ-081: meetings of 08/05, 08/12 and 08/19 approved: "3 reuniões seguidas"
    test('should read the meetings through the streak function', () async {
      final supabase = _FakeSupabase(
        answer: [
          _row('act-19', '2026-08-19', attendances: [_attendance('att-19', 'act-19', '2026-08-19', 'approved')]),
          _row('act-12', '2026-08-12', attendances: [_attendance('att-12', 'act-12', '2026-08-12', 'approved')]),
          _row('act-05', '2026-08-05', attendances: [_attendance('att-05', 'act-05', '2026-08-05', 'approved')]),
        ],
      );

      final activities = await MeetingStreakRemoteDataSource(supabase.client).streakActivities();

      expect(activities.map((item) => item.activity.startDate), [
        DateTime(2026, 8, 19),
        DateTime(2026, 8, 12),
        DateTime(2026, 8, 5),
      ]);
      expect(activities.first.attendances, [
        Attendance(
          id: 'att-19',
          activityId: 'act-19',
          memberId: 'joao',
          day: DateTime(2026, 8, 19),
          status: AttendanceStatus.approved,
        ),
      ]);
      final (method, uri) = supabase.calls.single;
      expect(method, 'POST');
      expect(uri.path, '/rest/v1/rpc/my_streak_activities');
      expect(MeetingStreakRemoteDataSource.streakActivitiesFunction, 'my_streak_activities');
    });

    // REQ-081: 08/05 approved, 08/12 canceled, 08/19 approved: "2 reuniões seguidas"
    test('should read the canceled meeting and the meeting of several days', () async {
      final supabase = _FakeSupabase(
        answer: [
          _row(
            'act-12',
            '2026-08-12',
            endDate: '2026-08-13',
            attendances: [
              _attendance('att-12', 'act-12', '2026-08-12', 'approved'),
              _attendance('att-13', 'act-12', '2026-08-13', 'rejected'),
            ],
          ),
          _row('act-05', '2026-08-05', canceledAt: '2026-08-01T12:00:00+00:00'),
        ],
      );

      final activities = await MeetingStreakRemoteDataSource(supabase.client).streakActivities();

      expect(activities.first.activity.endDate, DateTime(2026, 8, 13));
      expect(activities.first.attendances.map((item) => item.status), [
        AttendanceStatus.approved,
        AttendanceStatus.rejected,
      ]);
      expect(activities.last.activity.isCanceled, isTrue);
      expect(activities.last.attendances, isEmpty);
    });

    // REQ-081: no meeting that counts in the streak: 0 phrases
    test('should return an empty list when the function returns no rows', () async {
      expect(await MeetingStreakRemoteDataSource(_FakeSupabase().client).streakActivities(), isEmpty);
    });

    // REQ-081: without connection the streak fails instead of showing 0
    test('should fail with NetworkException when offline', () async {
      final dataSource = MeetingStreakRemoteDataSource(_FakeSupabase(offline: true).client);

      await expectLater(dataSource.streakActivities(), throwsA(isA<NetworkException>()));
    });
  });
}
