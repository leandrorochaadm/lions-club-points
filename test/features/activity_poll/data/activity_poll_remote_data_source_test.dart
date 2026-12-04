import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/activity_poll/data/datasources/activity_poll_remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/data/repositories/activity_poll_repository_impl.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A captured request, to check what the data source asked the database for.
class _Call {
  _Call(this.method, this.uri, this.body);

  final String method;
  final Uri uri;
  final String body;
}

const _row = {'id': 'p1', 'activity_id': 'a1', 'deadline': '2026-12-19T22:00:00+00:00'};

/// Fake server standing in for PostgREST.
class _FakeSupabase {
  _FakeSupabase({this.answer = _row, this.status = 201, this.offline = false});

  final Object answer;
  final int status;
  final bool offline;

  final List<_Call> calls = [];

  ActivityPollRemoteDataSource get dataSource => ActivityPollRemoteDataSource(
    SupabaseClient(
      'https://exemplo.supabase.co',
      'chave-de-teste',
      httpClient: MockClient((request) async {
        calls.add(_Call(request.method, request.url, request.body));
        if (offline) throw http.ClientException('Connection refused');

        return http.Response.bytes(
          utf8.encode(jsonEncode(answer)),
          status,
          headers: {'content-type': 'application/json; charset=utf-8'},
          // The SDK reads `response.request` while parsing the body.
          request: request,
        );
      }),
    ),
  );
}

Future<ActivityPoll> _create(_FakeSupabase fake, {DateTime? deadline}) => fake.dataSource.create(
  clubId: 'club-modelo',
  activityId: 'a1',
  deadline: deadline ?? DateTime.utc(2026, 12, 19, 22),
);

void main() {
  group('ActivityPollRemoteDataSource.create', () {
    // REQ-058: the poll of the dinner is stored with the deadline of 12/19 at 22:00 UTC
    test('should insert the poll with the deadline in UTC', () async {
      final fake = _FakeSupabase();

      final poll = await _create(fake);

      final call = fake.calls.single;
      expect(call.method, 'POST');
      expect(call.uri.path, '/rest/v1/activity_poll');
      expect(call.uri.queryParameters['select'], 'id,activity_id,deadline');
      expect(jsonDecode(call.body), {
        'club_id': 'club-modelo',
        'activity_id': 'a1',
        'deadline': '2026-12-19T22:00:00.000Z',
      });
      expect(poll, ActivityPoll(id: 'p1', activityId: 'a1', deadline: DateTime.utc(2026, 12, 19, 22)));
    });

    // REQ-058: a deadline given as a local instant is sent in UTC
    test('should send a local instant in UTC', () async {
      final fake = _FakeSupabase();

      await _create(fake, deadline: DateTime.utc(2026, 12, 19, 22).toLocal());

      expect((jsonDecode(fake.calls.single.body) as Map)['deadline'], '2026-12-19T22:00:00.000Z');
    });

    // REQ-058: a database refusal becomes a typed exception
    test('should map the refusals of the database', () async {
      _FakeSupabase refusal(String code, int status) =>
          _FakeSupabase(status: status, answer: {'code': code, 'message': 'refused'});

      await expectLater(_create(refusal('42501', 403)), throwsA(isA<PermissionDeniedException>()));
      await expectLater(_create(refusal('23505', 409)), throwsA(isA<DuplicateException>()));
      await expectLater(_create(refusal('23503', 409)), throwsA(isA<ValidationException>()));
    });

    // REQ-058: without internet the poll is not stored and a network exception is raised
    test('should map a network error', () async {
      await expectLater(_create(_FakeSupabase(offline: true)), throwsA(isA<NetworkException>()));
    });
  });

  group('ActivityPollRemoteDataSource.ofActivity', () {
    // REQ-059: the poll of the dinner is read before its date changes
    test('should read the poll of the activity', () async {
      final fake = _FakeSupabase(answer: [_row], status: 200);

      final poll = await fake.dataSource.ofActivity('a1');

      final call = fake.calls.single;
      expect(call.method, 'GET');
      expect(call.uri.path, '/rest/v1/activity_poll');
      expect(call.uri.queryParameters, {'select': 'id,activity_id,deadline', 'activity_id': 'eq.a1'});
      expect(poll, ActivityPoll(id: 'p1', activityId: 'a1', deadline: DateTime.utc(2026, 12, 19, 22)));
    });

    // REQ-059: an activity without a poll answers nothing
    test('should return null without a poll', () async {
      final fake = _FakeSupabase(answer: const <Object>[], status: 200);

      expect(await fake.dataSource.ofActivity('a1'), isNull);
    });

    // REQ-059: without internet the poll is not read
    test('should fail to read the poll offline', () async {
      await expectLater(_FakeSupabase(offline: true).dataSource.ofActivity('a1'), throwsA(isA<NetworkException>()));
    });
  });

  group('ActivityPollRemoteDataSource.restart', () {
    const restartedRow = {'id': 'p1', 'activity_id': 'a1', 'deadline': '2026-12-26T22:00:00+00:00'};
    final deadline = DateTime.utc(2026, 12, 26, 22);

    // REQ-059: dinner moved to 27/12 with a new deadline on 26/12 at 18h00 in Rondonia
    test('should call restart_activity_poll with the deadline in UTC', () async {
      final fake = _FakeSupabase(answer: restartedRow, status: 200);

      final poll = await fake.dataSource.restart(activityId: 'a1', deadline: deadline.toLocal());

      final call = fake.calls.single;
      expect(call.method, 'POST');
      expect(call.uri.path, '/rest/v1/rpc/restart_activity_poll');
      expect(jsonDecode(call.body), {'p_activity_id': 'a1', 'p_deadline': '2026-12-26T22:00:00.000Z'});
      expect(poll, ActivityPoll(id: 'p1', activityId: 'a1', deadline: deadline));
    });

    // REQ-059: a restart refused by the database becomes a permission failure
    test('should map a denied restart', () async {
      final fake = _FakeSupabase(status: 403, answer: {'code': '42501', 'message': 'refused'});

      final result = await ActivityPollRepositoryImpl(fake.dataSource).restart(activityId: 'a1', deadline: deadline);

      expect(result.failureOrNull, isA<PermissionDenied>());
    });

    // REQ-059: without internet the poll is not restarted
    test('should fail offline', () async {
      final fake = _FakeSupabase(offline: true);

      final result = await ActivityPollRepositoryImpl(fake.dataSource).restart(activityId: 'a1', deadline: deadline);

      expect(result.failureOrNull, isA<NetworkFailure>());
    });
  });
}
