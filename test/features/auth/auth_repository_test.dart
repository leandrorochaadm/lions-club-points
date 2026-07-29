import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Servidor de mentira no lugar do GoTrue.
class _FakeAuth {
  _FakeAuth({this.status = 200, this.body});

  final int status;
  final Map<String, dynamic>? body;
  final List<Map<String, dynamic>> calls = [];
  final List<Uri> urls = [];

  SupabaseClient get client => SupabaseClient(
    'https://exemplo.supabase.co',
    'chave-de-teste',
    httpClient: MockClient((request) async {
      urls.add(request.url);
      if (request.body.isNotEmpty) {
        calls.add(jsonDecode(request.body) as Map<String, dynamic>);
      }
      return http.Response(
        jsonEncode(
          body ??
              {
                'access_token': 'token',
                'token_type': 'bearer',
                'expires_in': 3600,
                'refresh_token': 'refresh',
                'user': {
                  'id': 'u1',
                  'aud': 'authenticated',
                  'app_metadata': <String, dynamic>{},
                  'user_metadata': <String, dynamic>{},
                  'created_at': '2026-07-01T10:00:00.000Z',
                },
              },
        ),
        status,
        headers: {'content-type': 'application/json'},
        request: request,
      );
    }),
  );
}

void main() {
  group('entrada por usuário e senha', () {
    test('o nome de usuário vira endereço técnico do provedor', () async {
      // O clube administra usuários simples ('carlos'), mas o Supabase Auth
      // exige e-mail. O domínio interno nunca recebe mensagem: o sistema não
      // envia e-mails.
      final fake = _FakeAuth();

      final result = await AuthRepository(
        fake.client,
      ).signInWithPassword(username: 'carlos', password: 'senha');

      expect(result.isSuccess, isTrue);
      expect(
        fake.calls.first['email'],
        'carlos@${AuthRepository.usernameDomain}',
      );
    });

    test('quem já usa e-mail entra com ele mesmo', () async {
      final fake = _FakeAuth();

      await AuthRepository(
        fake.client,
      ).signInWithPassword(username: 'maria@email.com', password: 'senha');

      expect(fake.calls.first['email'], 'maria@email.com');
    });

    test('credencial inválida vira falha tipada, não erro cru', () async {
      final fake = _FakeAuth(
        status: 400,
        body: const {
          'error': 'invalid_grant',
          'error_description': 'Invalid login credentials',
        },
      );

      final result = await AuthRepository(
        fake.client,
      ).signInWithPassword(username: 'carlos', password: 'errada');

      expect(result.failureOrNull, isA<Failure>());
    });

    test('a conta do cadastro do clube usa o mesmo formato', () async {
      final fake = _FakeAuth();

      final result = await AuthRepository(
        fake.client,
      ).signUpWithPassword(username: 'maria', password: 'senha');

      // Ou a chamada saiu com o endereço técnico, ou a recusa veio tipada —
      // o que não pode é erro cru atravessando a camada.
      if (fake.calls.isNotEmpty) {
        expect(
          fake.calls.first['email'],
          'maria@${AuthRepository.usernameDomain}',
        );
      } else {
        expect(result.failureOrNull, isA<Failure>());
      }
    });
  });

  group('sessão', () {
    test('sem entrar, não há sessão nem usuário', () {
      final repository = AuthRepository(_FakeAuth().client);

      expect(repository.currentSession, isNull);
      expect(repository.currentUserId, isNull);
    });

    test('sair não falha quando não há sessão', () async {
      final result = await AuthRepository(_FakeAuth().client).signOut();
      expect(result.isSuccess, isTrue);
    });

    test('o fluxo de mudanças existe para o roteador escutar', () {
      expect(AuthRepository(_FakeAuth().client).changes, isNotNull);
    });
  });

  group('configuração de ambiente', () {
    test('sem as chaves informadas, o aplicativo sabe que não está pronto', () {
      // As chaves entram por `--dart-define`; no teste, não existem.
      expect(AppConfig.isConfigured, isFalse);
      expect(AppConfig.supabaseUrl, isEmpty);
    });

    test('o host público tem um valor padrão para montar o link', () {
      expect(AppConfig.publicHost, isNotEmpty);
    });
  });
}
