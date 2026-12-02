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
      // Uma RPC sem argumentos envia o corpo `null` — que não é vazio e não
      // é objeto. Sem esta guarda, o próprio auxiliar de teste estoura.
      final sent = request.body.isEmpty ? null : jsonDecode(request.body);
      if (sent is Map<String, dynamic>) calls.add(sent);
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

/// Sessão como o GoTrue a devolve, com o que os casos precisam variar: o
/// endereço da conta e as marcações guardadas no provedor.
Map<String, dynamic> _session({
  String email = 'carlos@clube.invalid',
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

    test('o login exibido é o usuário, sem o domínio técnico', () async {
      // É contra este valor que a tela de troca compara a senha nova, e é ele
      // que a pessoa reconhece. Mostrar 'carlos@...' assustaria quem nunca deu
      // e-mail nenhum ao clube.
      final fake = _FakeAuth(
        body: _session(email: 'carlos@${AuthRepository.usernameDomain}'),
      );
      final repository = AuthRepository(fake.client);

      await repository.signInWithPassword(username: 'carlos', password: 'x');

      expect(repository.currentLogin, 'carlos');
    });
  });

  group('platform admin', () {
    test('the flag comes with the account at sign-in', () async {
      final fake = _FakeAuth(
        body: _session(appMetadata: {AuthRepository.platformAdminClaim: true}),
      );
      final repository = AuthRepository(fake.client);

      await repository.signInWithPassword(username: 'carlos', password: 'x');

      expect(repository.isPlatformAdmin, isTrue);
    });

    test('without the flag, the account is not an admin', () async {
      final fake = _FakeAuth(body: _session());
      final repository = AuthRepository(fake.client);

      await repository.signInWithPassword(username: 'carlos', password: 'x');

      expect(repository.isPlatformAdmin, isFalse);
    });

    test('the flag in user_metadata does not count', () async {
      // `user_metadata` is writable by the user through `updateUser`; only
      // `app_metadata` is written by the server.
      final fake = _FakeAuth(
        body: _session(metadata: {AuthRepository.platformAdminClaim: true}),
      );
      final repository = AuthRepository(fake.client);

      await repository.signInWithPassword(username: 'carlos', password: 'x');

      expect(repository.isPlatformAdmin, isFalse);
    });

    test('signed out is not an admin', () {
      expect(AuthRepository(_FakeAuth().client).isPlatformAdmin, isFalse);
    });
  });

  group('senha inicial', () {
    test('a marcação vem do provedor, não de tabela nossa', () async {
      // Assim a marcação acompanha a conta mesmo se o vínculo com o clube for
      // refeito — o roteador lê isto e não deixa passar da tela de troca.
      final fake = _FakeAuth(
        body: _session(metadata: {AuthRepository.initialPasswordFlag: true}),
      );
      final repository = AuthRepository(fake.client);

      await repository.signInWithPassword(username: 'carlos', password: 'x');

      expect(repository.mustChangePassword, isTrue);
    });

    test('sem a marcação, ninguém é mandado trocar a senha', () async {
      final fake = _FakeAuth(body: _session());
      final repository = AuthRepository(fake.client);

      await repository.signInWithPassword(username: 'carlos', password: 'x');

      expect(repository.mustChangePassword, isFalse);
    });

    test('trocar a própria senha apaga a marcação', () async {
      // Sem apagar, a pessoa trocaria a senha e continuaria presa na tela de
      // troca, sem entender o que faltou.
      // Trocar a própria senha exige sessão aberta — é o que dispensa
      // privilégio administrativo e faz este caminho funcionar direto do
      // aplicativo.
      final fake = _FakeAuth(body: _session());
      final repository = AuthRepository(fake.client);
      await repository.signInWithPassword(username: 'carlos', password: 'x');

      final result = await repository.changeOwnPassword('senha-nova-do-carlos');

      expect(result.isSuccess, isTrue);
      final sent = fake.calls.last;
      expect(sent['password'], 'senha-nova-do-carlos');
      expect(
        (sent['data'] as Map)[AuthRepository.initialPasswordFlag],
        isFalse,
      );
    });

    test('recusa do provedor ao trocar a senha chega tipada', () async {
      final fake = _FakeAuth(
        status: 400,
        body: const {'error': 'weak_password', 'error_description': 'curta'},
      );

      final result = await AuthRepository(fake.client).changeOwnPassword('123');

      expect(result.failureOrNull, isA<Failure>());
    });
  });

  group('aviso do dirigente', () {
    test('a marcação vem do provedor, como a da senha inicial', () async {
      // **Na conta, e não no aparelho.** O clube troca de celular e entra do
      // computador da secretaria; guardar isso localmente faria o aviso voltar
      // como se fosse a primeira vez.
      final fake = _FakeAuth(
        body: _session(metadata: {AuthRepository.officerNoticeFlag: true}),
      );
      final repository = AuthRepository(fake.client);

      await repository.signInWithPassword(username: 'carlos', password: 'x');

      expect(repository.sawOfficerNotice, isTrue);
    });

    test('sem a marcação, o aviso ainda não foi lido', () async {
      final fake = _FakeAuth(body: _session());
      final repository = AuthRepository(fake.client);

      await repository.signInWithPassword(username: 'carlos', password: 'x');

      expect(repository.sawOfficerNotice, isFalse);
    });

    test('confirmar o aviso grava a marcação, e só ela', () async {
      // Sem senha junto: aqui não se troca credencial nenhuma.
      final fake = _FakeAuth(body: _session());
      final repository = AuthRepository(fake.client);
      await repository.signInWithPassword(username: 'carlos', password: 'x');

      final result = await repository.markOfficerNoticeSeen();

      expect(result.isSuccess, isTrue);
      final sent = fake.calls.last;
      expect((sent['data'] as Map)[AuthRepository.officerNoticeFlag], isTrue);
      expect(sent.containsKey('password'), isFalse);
    });

    test('recusa do provedor chega tipada, para quem chama poder ignorá-la', () async {
      // Falhar aqui é barato: o aviso reaparece no próximo acesso. O que não
      // pode é chegar exceção crua à tela.
      final fake = _FakeAuth(status: 400, body: const {'error': 'nope'});

      final result = await AuthRepository(fake.client).markOfficerNoticeSeen();

      expect(result.failureOrNull, isA<Failure>());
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
