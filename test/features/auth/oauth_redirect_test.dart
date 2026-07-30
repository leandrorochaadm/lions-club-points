import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:url_launcher_platform_interface/link.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

/// O retorno do Google precisa cair de volta em quem começou o fluxo.
///
/// Sem `redirectTo`, o GoTrue devolve a pessoa para a **Site URL** do projeto
/// Supabase — que aponta para produção. Quem autoriza em `localhost` terminaria
/// no aplicativo publicado, com a sessão aberta no lugar errado; e o dia em que
/// existir um segundo endereço (domínio próprio), todo mundo cairia no primeiro.
///
/// Os dois caminhos são observados de fora, e por portas diferentes — porque o
/// SDK os trata de forma diferente:
///
/// - **entrar** (`signInWithGoogle`) monta a URL localmente e pede ao navegador
///   que a abra; o `redirect_to` aparece nela, e a implementação do
///   `url_launcher` é substituída para guardá-la em vez de abrir;
/// - **ligar a conta** (`linkGoogle`) pede a URL ao servidor; o `redirect_to`
///   aparece na requisição, capturada por um `httpClient` falso.
///
/// Nenhum deles usa rede de verdade nem fala com o projeto Supabase.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeLauncher launcher;
  late SupabaseClient client;

  setUp(() {
    launcher = _FakeLauncher();
    UrlLauncherPlatform.instance = launcher;
    client = SupabaseClient(
      'https://projeto.supabase.co',
      'chave-publicavel-de-teste',
      // O fluxo é PKCE, como em produção, e ele guarda o verificador antes de
      // montar a URL. Em produção quem fornece o depósito é
      // `Supabase.initialize`; aqui, memória — o teste não persiste nada.
      authOptions: AuthClientOptions(pkceAsyncStorage: _MemoryStorage()),
    );
  });

  tearDown(() async => client.dispose());

  test('entrar com Google volta para a origem de onde a pessoa saiu', () async {
    final repository = AuthRepository(client, origin: 'http://localhost:8080');

    final result = await repository.signInWithGoogle();

    expect(result.isSuccess, isTrue);
    expect(launcher.opened, hasLength(1));
    expect(
      _launchedRedirect(launcher),
      'http://localhost:8080',
      reason: 'sem isto o retorno cai na Site URL, que é a produção',
    );
  });

  test('a origem vai inteira, com esquema e porta', () async {
    // O endereço precisa casar com a lista de **Redirect URLs** do projeto
    // (ver `supabase/SETUP.md`). Endereço fora da lista é ignorado em silêncio
    // e cai na Site URL de novo — então esquema e porta não são detalhe.
    final repository = AuthRepository(
      client,
      origin: 'https://lions-pontos.tektonsoftwares.workers.dev',
    );

    await repository.signInWithGoogle();

    expect(
      _launchedRedirect(launcher),
      'https://lions-pontos.tektonsoftwares.workers.dev',
    );
  });

  test('é a origem, não a página em que a pessoa estava', () async {
    // Quem escolhe a tela do retorno é o roteador, lendo a sessão e a marcação
    // de senha inicial. Devolver a rota exata levaria de volta a uma tela que
    // talvez nem seja mais a certa depois de entrar.
    final repository = AuthRepository(
      client,
      origin: Uri.parse('http://localhost:8080/entrar?erro=1').origin,
    );

    await repository.signInWithGoogle();

    final redirect = _launchedRedirect(launcher);
    expect(redirect, 'http://localhost:8080');
    expect(redirect, isNot(contains('/entrar')));
    expect(redirect, isNot(contains('erro')));
  });

  test('fora da web não há origem para informar', () async {
    // `Uri.base` na máquina virtual é um caminho de arquivo, e `origin` lança.
    // O aplicativo é web, então este caso só acontece em teste — mas precisa
    // não explodir: `signInWithGoogle` seria uma exceção crua subindo.
    final repository = AuthRepository(client);

    final result = await repository.signInWithGoogle();

    expect(result.isSuccess, isTrue);
    expect(launcher.opened, hasLength(1));
    expect(_launchedRedirect(launcher), isNull);
  });

  test('ligar a conta do Google volta para a mesma origem', () async {
    // O outro caminho, o da tela de primeiro acesso. Ele pede a URL ao
    // servidor em vez de montá-la localmente — então o `redirect_to` aparece na
    // requisição, e é ali que este teste olha.
    final requests = <Uri>[];
    final logged = SupabaseClient(
      'https://projeto.supabase.co',
      'chave-publicavel-de-teste',
      authOptions: AuthClientOptions(pkceAsyncStorage: _MemoryStorage()),
      httpClient: MockClient((request) async {
        requests.add(request.url);
        return http.Response(
          '{"url":"https://accounts.google.com/o/oauth2"}',
          200,
        );
      }),
    );
    addTearDown(logged.dispose);
    await logged.auth.setInitialSession(_sessionJson);

    final result = await AuthRepository(
      logged,
      origin: 'http://localhost:8080',
    ).linkGoogle();

    expect(result.isSuccess, isTrue);
    final authorize = requests.singleWhere(
      (uri) => uri.path.endsWith('/user/identities/authorize'),
    );
    expect(authorize.queryParameters['redirect_to'], 'http://localhost:8080');
  });
}

/// Sessão semeada à mão, para o caminho que exige estar dentro do sistema.
///
/// Ligar a conta do Google acontece **depois** de entrar — é a tela de primeiro
/// acesso. Sem sessão, o SDK recusa antes de chegar ao `redirect_to`.
final String _sessionJson = jsonEncode({
  'access_token': 'token-de-teste',
  'token_type': 'bearer',
  'expires_in': 3600,
  'refresh_token': 'refresh-de-teste',
  'user': {
    'id': '00000000-0000-0000-0000-000000000001',
    'aud': 'authenticated',
    'email': '69999990002@clube.invalid',
    'app_metadata': <String, dynamic>{},
    'user_metadata': <String, dynamic>{},
    'created_at': '2026-07-01T00:00:00Z',
  },
});

/// O `redirect_to` da URL que o Supabase mandou abrir, ou `null` se não foi
/// informado.
String? _launchedRedirect(_FakeLauncher launcher) =>
    Uri.parse(launcher.opened.single).queryParameters['redirect_to'];

/// Depósito do verificador do PKCE, em memória.
class _MemoryStorage extends GotrueAsyncStorage {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _values[key];

  @override
  Future<void> setItem({required String key, required String value}) async =>
      _values[key] = value;

  @override
  Future<void> removeItem({required String key}) async => _values.remove(key);
}

/// Implementação falsa do `url_launcher`: guarda o endereço em vez de abrir.
///
/// É o último passo de `signInWithOAuth` — o Supabase monta a URL do provedor e
/// pede ao navegador que a abra. Guardá-la aqui é o que permite conferir o
/// `redirect_to` sem navegador e sem rede.
class _FakeLauncher extends UrlLauncherPlatform
    with MockPlatformInterfaceMixin {
  final List<String> opened = <String>[];

  @override
  LinkDelegate? get linkDelegate => null;

  @override
  Future<bool> canLaunch(String url) async => true;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    opened.add(url);
    return true;
  }
}
