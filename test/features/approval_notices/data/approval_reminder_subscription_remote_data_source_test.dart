import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/approval_notices/data/datasources/approval_reminder_subscription_remote_data_source.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/push_subscription_keys.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/push_subscription_save_outcome.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Fake server standing in for PostgREST.
class _FakeSupabase {
  _FakeSupabase({this.answer = 'saved', this.status = 200});

  final Object? answer;
  final int status;

  final List<http.Request> calls = [];

  ApprovalReminderSubscriptionRemoteDataSource get dataSource => ApprovalReminderSubscriptionRemoteDataSource(
    SupabaseClient(
      'https://exemplo.supabase.co',
      'chave-de-teste',
      httpClient: MockClient((request) async {
        calls.add(request);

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

const _keys = PushSubscriptionKeys(endpoint: 'https://push.exemplo.test/a', p256dh: 'p256dh-key', auth: 'auth-key');

const _serverError = {'code': 'XX000', 'message': 'internal error'};

void main() {
  group('ApprovalReminderSubscriptionRemoteDataSource', () {
    // REQ-039: saving sends the subscription of the device, and nothing about club or user
    test('should call save_my_push_subscription with the subscription and read saved', () async {
      final fake = _FakeSupabase();

      final outcome = await fake.dataSource.save(_keys);

      expect(fake.calls.single.method, 'POST');
      expect(fake.calls.single.url.path, endsWith('/rest/v1/rpc/save_my_push_subscription'));
      expect(jsonDecode(fake.calls.single.body), {
        'p_endpoint': 'https://push.exemplo.test/a',
        'p_p256dh': 'p256dh-key',
        'p_auth': 'auth-key',
      });
      expect(outcome, PushSubscriptionSaveOutcome.saved);
    });

    // REQ-039: a member asking for the reminder is answered not_board
    test('should read not_board', () async {
      final fake = _FakeSupabase(answer: 'not_board');

      expect(await fake.dataSource.save(_keys), PushSubscriptionSaveOutcome.notBoard);
    });

    // REQ-039: removing sends only the endpoint of the device
    test('should call delete_my_push_subscription with the endpoint', () async {
      final fake = _FakeSupabase(answer: null);

      await fake.dataSource.delete('https://push.exemplo.test/a');

      expect(fake.calls.single.method, 'POST');
      expect(fake.calls.single.url.path, endsWith('/rest/v1/rpc/delete_my_push_subscription'));
      expect(jsonDecode(fake.calls.single.body), {'p_endpoint': 'https://push.exemplo.test/a'});
    });

    // REQ-039: a server error becomes a typed exception
    test('should throw an UnexpectedException when the server fails', () async {
      final fake = _FakeSupabase(status: 500, answer: _serverError);

      await expectLater(fake.dataSource.save(_keys), throwsA(isA<UnexpectedException>()));
      await expectLater(fake.dataSource.delete(_keys.endpoint), throwsA(isA<UnexpectedException>()));
    });

    // REQ-039: an unknown answer from the server becomes a typed exception
    test('should throw an AppException when the outcome is unknown', () async {
      final fake = _FakeSupabase(answer: 'whatever');

      await expectLater(fake.dataSource.save(_keys), throwsA(isA<AppException>()));
    });
  });
}
