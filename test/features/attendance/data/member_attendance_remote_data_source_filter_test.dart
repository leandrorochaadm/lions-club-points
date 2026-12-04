import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/features/attendance/data/datasources/member_attendance_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('MemberAttendanceRemoteDataSource with a status filter', () {
    late List<(Uri, String)> calls;
    late MemberAttendanceRemoteDataSource dataSource;

    setUp(() {
      calls = [];
      dataSource = MemberAttendanceRemoteDataSource(
        SupabaseClient(
          'https://exemplo.supabase.co',
          'chave-de-teste',
          httpClient: MockClient((request) async {
            calls.add((request.url, request.body));
            return http.Response('[]', 200, headers: {'content-type': 'application/json'}, request: request);
          }),
        ),
      );
    });

    // REQ-028: João chooses "Canceladas", with the meeting of 08/12 canceled: 1 attendance, the one of 08/12
    test('should send p_status when filtering', () async {
      await dataSource.listMine(limit: 21, offset: 0, status: AttendanceStatus.canceled);

      final (uri, body) = calls.single;
      expect(uri.path, '/rest/v1/rpc/my_attendances');
      expect(jsonDecode(body), {'p_limit': 21, 'p_offset': 0, 'p_status': 'canceled'});
    });

    // REQ-028: each status goes to the server with its own text
    test('should send the api value of every status', () async {
      for (final status in AttendanceStatus.values) {
        await dataSource.listMine(limit: 21, offset: 0, status: status);
      }

      expect(
        [for (final (_, body) in calls) (jsonDecode(body) as Map<String, dynamic>)['p_status']],
        ['pending', 'approved', 'rejected', 'canceled'],
      );
    });
  });
}
