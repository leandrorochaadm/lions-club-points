import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_outcome.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A captured request, to check what the data source asked the database for.
class _Call {
  _Call(this.method, this.uri, this.body);

  final String method;
  final Uri uri;
  final String body;
}

/// Fake server standing in for PostgREST.
class _FakeSupabase {
  _FakeSupabase({this.answer = 'redeemed', this.status = 200});

  final Object answer;
  final int status;

  final List<_Call> calls = [];

  AccessLinkRemoteDataSource get dataSource => AccessLinkRemoteDataSource(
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

const _invalidData = {'code': '23514', 'message': 'Confira os dados informados.'};

Future<AccessLinkRedeemOutcome> _redeem(_FakeSupabase fake) =>
    fake.dataSource.redeem(token: 'tok-joao', whatsApp: '69999990001', password: 'abcdefgh');

void main() {
  group('AccessLinkRemoteDataSource.redeem', () {
    // REQ-015: link of João Silva saved with (69) 99999-0001: the request carries token, WhatsApp and password
    test('should call redeem_access_link with token, WhatsApp and password', () async {
      final fake = _FakeSupabase();

      final outcome = await _redeem(fake);

      expect(fake.calls.single.method, 'POST');
      expect(fake.calls.single.uri.path, endsWith('/rpc/redeem_access_link'));
      expect(jsonDecode(fake.calls.single.body), {
        'p_token': 'tok-joao',
        'p_whatsapp': '69999990001',
        'p_password': 'abcdefgh',
      });
      expect(outcome, AccessLinkRedeemOutcome.redeemed);
    });

    // REQ-015: the refusals of the database are read as outcomes
    test('should read the refusals of the database', () async {
      expect(await _redeem(_FakeSupabase(answer: 'link_not_valid')), AccessLinkRedeemOutcome.linkNotValid);
      expect(await _redeem(_FakeSupabase(answer: 'whatsapp_in_use')), AccessLinkRedeemOutcome.whatsAppInUse);
    });

    // REQ-015: an unknown answer of the database becomes a typed exception
    test('should throw an AppException for an unknown answer', () async {
      await expectLater(_redeem(_FakeSupabase(answer: 'expired_link')), throwsA(isA<AppException>()));
    });

    // REQ-015: data refused by the database with 23514 becomes a validation exception
    test('should throw a ValidationException when the database refuses with 23514', () async {
      final fake = _FakeSupabase(status: 400, answer: _invalidData);

      await expectLater(_redeem(fake), throwsA(isA<ValidationException>()));
    });

    // REQ-015: a server error while saving the access becomes a typed exception
    test('should throw an AppException when the server fails', () async {
      final fake = _FakeSupabase(status: 500, answer: _serverError);

      await expectLater(_redeem(fake), throwsA(isA<AppException>()));
    });
  });
}
