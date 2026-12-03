import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/membership_request/data/datasources/membership_decision_remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A captured request, to check what the data source asked the database for.
class _Call {
  _Call(this.method, this.uri, this.body);

  final String method;
  final Uri uri;
  final String body;
}

/// Fake server standing in for PostgREST. [answer] is a list or a text.
class _FakeSupabase {
  _FakeSupabase({this.answer = 'decided', this.status = 200});

  final Object answer;
  final int status;

  final List<_Call> calls = [];

  MembershipDecisionRemoteDataSource get dataSource => MembershipDecisionRemoteDataSource(
    SupabaseClient(
      'https://exemplo.supabase.co',
      'chave-de-teste',
      httpClient: MockClient((request) async {
        calls.add(_Call(request.method, request.url, request.body));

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

const _serverError = {'code': 'XX000', 'message': 'internal error'};

void main() {
  group('MembershipDecisionRemoteDataSource', () {
    // REQ-037: request of "Carlos Pereira", (69) 99999-0004: the board sees 1 request with name, Club and WhatsApp
    test('should read the pending requests with name, club and WhatsApp', () async {
      final fake = _FakeSupabase(
        answer: const [
          {
            'id': 'r1',
            'club_id': 'club-modelo',
            'club_name': 'Lions Clube Modelo',
            'full_name': 'Carlos Pereira',
            'whatsapp': '69999990004',
            'status': 'pending',
            'created_at': '2026-12-03T23:00:00.000Z',
            'decided_at': null,
          },
        ],
      );

      final requests = await fake.dataSource.pending();

      expect(fake.calls.single.uri.path, endsWith('/rpc/club_membership_requests'));
      expect(requests, [
        MembershipRequest(
          id: 'r1',
          clubId: 'club-modelo',
          fullName: 'Carlos Pereira',
          whatsApp: '69999990004',
          status: MembershipRequestStatus.pending,
          createdAt: DateTime.utc(2026, 12, 3, 23),
          clubName: 'Lions Clube Modelo',
        ),
      ]);
    });

    // REQ-037: with nothing waiting the list is empty
    test('should return an empty list when nothing is pending', () async {
      final fake = _FakeSupabase(answer: const <Object>[]);

      expect(await fake.dataSource.pending(), isEmpty);
      expect(fake.calls, hasLength(1));
    });

    // REQ-037: approving sends the request id and reads the answer
    test('should call approve_membership_request with the request id', () async {
      final fake = _FakeSupabase();

      final outcome = await fake.dataSource.approve('r1');

      expect(fake.calls.single.method, 'POST');
      expect(fake.calls.single.uri.path, endsWith('/rpc/approve_membership_request'));
      expect(jsonDecode(fake.calls.single.body), {'p_request_id': 'r1'});
      expect(outcome, MembershipDecisionOutcome.decided);
    });

    // REQ-037: rejecting sends the request id and reads the answer
    test('should call reject_membership_request with the request id', () async {
      final fake = _FakeSupabase();

      final outcome = await fake.dataSource.reject('r1');

      expect(fake.calls.single.method, 'POST');
      expect(fake.calls.single.uri.path, endsWith('/rpc/reject_membership_request'));
      expect(jsonDecode(fake.calls.single.body), {'p_request_id': 'r1'});
      expect(outcome, MembershipDecisionOutcome.decided);
    });

    // REQ-037: an unknown answer from the server becomes a typed exception
    test('should throw an AppException when the outcome is unknown', () async {
      final fake = _FakeSupabase(answer: 'whatever');

      await expectLater(fake.dataSource.approve('r1'), throwsA(isA<AppException>()));
      await expectLater(fake.dataSource.reject('r1'), throwsA(isA<AppException>()));
    });

    // REQ-037: a server error while listing or deciding becomes a typed exception
    test('should throw an AppException when the server fails', () async {
      final fake = _FakeSupabase(status: 500, answer: _serverError);

      await expectLater(fake.dataSource.pending(), throwsA(isA<AppException>()));
      await expectLater(fake.dataSource.approve('r1'), throwsA(isA<AppException>()));
      await expectLater(fake.dataSource.reject('r1'), throwsA(isA<AppException>()));
    });
  });
}
