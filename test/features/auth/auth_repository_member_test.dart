import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Fake server standing in for GoTrue.
class _FakeAuth {
  _FakeAuth(this.body);

  final Map<String, dynamic> body;
  final List<Map<String, dynamic>> calls = [];

  SupabaseClient get client => SupabaseClient(
    'https://exemplo.supabase.co',
    'chave-de-teste',
    httpClient: MockClient((request) async {
      final sent = request.body.isEmpty ? null : jsonDecode(request.body);
      if (sent is Map<String, dynamic>) calls.add(sent);
      return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'}, request: request);
    }),
  );
}

/// A session as GoTrue returns it, with the account markers each case varies.
Map<String, dynamic> _session({
  String email = '69999990001@clube.invalid',
  Map<String, dynamic> metadata = const {},
  Map<String, dynamic> appMetadata = const {},
}) => {
  'access_token': 'token',
  'token_type': 'bearer',
  'expires_in': 3600,
  'refresh_token': 'refresh',
  'user': {
    'id': 'u1',
    'aud': 'authenticated',
    'email': email,
    'app_metadata': appMetadata,
    'user_metadata': metadata,
    'created_at': '2026-07-01T10:00:00.000Z',
  },
};

Future<AuthRepository> _signedIn(_FakeAuth fake) async {
  final repository = AuthRepository(fake.client);
  final result = await repository.signInWithPassword(username: '(69) 99999-0001', password: 'abcdefgh');
  expect(result.isSuccess, isTrue);
  return repository;
}

void main() {
  group('member claim', () {
    // REQ-001: João, an approved Member, with WhatsApp (69) 99999-0001 and the right password, signs in as a member
    test('should be a member when app_metadata has the member claim', () async {
      final fake = _FakeAuth(_session(appMetadata: {AuthRepository.memberClaim: true}));

      final repository = await _signedIn(fake);

      expect(fake.calls.first['email'], '69999990001@clube.invalid');
      expect(repository.isMember, isTrue);
    });

    // REQ-001: a board account, without the member claim, is not a member
    test('should not be a member without the claim', () async {
      final repository = await _signedIn(_FakeAuth(_session(email: 'carlos@clube.invalid')));

      expect(repository.isMember, isFalse);
    });

    // REQ-001: the member claim written in user_metadata, which the user can change, does not count
    test('should ignore the member claim in user_metadata', () async {
      final repository = await _signedIn(_FakeAuth(_session(metadata: {AuthRepository.memberClaim: true})));

      expect(repository.isMember, isFalse);
    });

    // REQ-001: signed out, nobody is a member
    test('should not be a member when signed out', () {
      expect(AuthRepository(_FakeAuth(_session()).client).isMember, isFalse);
    });
  });
}
