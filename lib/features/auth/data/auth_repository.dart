import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/error_mapper.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Entrada no sistema.
///
/// Só existem contas para as duas pessoas do clube e para o administrador da
/// plataforma. O associado **não** é usuário: não se cadastra, não tem senha e
/// nunca autentica.
///
/// Duas formas de entrar, ambas do Supabase Auth: Google, ou usuário e senha
/// administrados pelo próprio clube. **O sistema não envia e-mails** — não há
/// recuperação de senha por link, e é por isso que a redefinição passa pela
/// outra pessoa do clube.
class AuthRepository {
  /// [origin] existe para o teste: fora da web não há origem para `Uri.base`
  /// oferecer, e é justamente a origem que o retorno do OAuth precisa levar.
  /// Em produção fica `null` e quem responde é [_returnUrl].
  const AuthRepository(this._client, {@visibleForTesting String? origin})
    : _origin = origin;

  /// Domínio interno usado para transformar o nome de usuário escolhido pelo
  /// clube num e-mail, formato que o Supabase Auth exige.
  ///
  /// Nunca recebe mensagem: é endereço técnico, não caixa de correio. Fica
  /// aqui, na camada de dados, porque é detalhe do provedor de autenticação e
  /// não uma regra do clube.
  ///
  /// **`.invalid`, e não `.local`.** O Supabase Auth recusa `.local` com
  /// `email_address_invalid` — verificado contra o projeto real. Já `.invalid`
  /// é reservado pela RFC 2606: passa na validação de formato e nunca terá
  /// dono, então nenhuma mensagem chega a alguém por engano.
  static const String usernameDomain = 'clube.invalid';

  /// Chave gravada na conta enquanto a senha for a inicial.
  static const String initialPasswordFlag = 'senha_inicial';

  final SupabaseClient _client;

  final String? _origin;

  /// `true` quando a conta já entra pelo Google.
  ///
  /// A identidade do Google é **acrescentada** à conta que já existe, e não
  /// uma conta nova: assim o vínculo com o clube — que aponta para um
  /// identificador só — continua valendo, e a pessoa passa a poder entrar dos
  /// dois jeitos.
  bool get hasGoogleIdentity =>
      _client.auth.currentUser?.identities?.any(
        (identity) => identity.provider == 'google',
      ) ??
      false;

  /// Sessão em andamento, ou `null`.
  Session? get currentSession => _client.auth.currentSession;

  String? get currentUserId => _client.auth.currentUser?.id;

  /// Emite a cada entrada e saída — é o que faz o roteador reagir.
  Stream<AuthState> get changes => _client.auth.onAuthStateChange;

  Future<Result<void>> signInWithPassword({
    required String username,
    required String password,
  }) => guard(() async {
    try {
      await _client.auth.signInWithPassword(
        email: _asEmail(username),
        password: password,
      );
    } catch (error) {
      throw mapSupabaseError(error);
    }
  });

  Future<Result<void>> signInWithGoogle() => guard(() async {
    try {
      await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: _returnUrl,
      );
    } catch (error) {
      throw mapSupabaseError(error);
    }
  });

  /// Cria a conta de **outra pessoa**, sem trocar a sessão de quem está
  /// usando o sistema, e devolve o identificador dela.
  ///
  /// É o caminho de conceder acesso ao secretário. `signUp` no cliente do
  /// aplicativo derrubaria o presidente e o deixaria logado como o secretário
  /// no meio da concessão — por isso a conta é criada num cliente isolado, que
  /// não guarda sessão nenhuma.
  Future<Result<String>> createAccountFor({
    required String username,
    required String password,
  }) => guard(() async {
    final isolated = SupabaseClient(
      AppConfig.supabaseUrl,
      AppConfig.supabaseAnonKey,
    );
    try {
      final response = await isolated.auth.signUp(
        email: _asEmail(username),
        password: password,
        // Marca que a senha ainda é a inicial — o WhatsApp da própria pessoa.
        // O roteador lê isto e não deixa passar da tela de troca.
        data: const {initialPasswordFlag: true},
      );
      final id = response.user?.id;
      if (id == null) throw const AuthenticationException();
      return id;
    } catch (error) {
      throw mapSupabaseError(error);
    } finally {
      await isolated.dispose();
    }
  });

  /// Cria a conta de quem está cadastrando o clube.
  ///
  /// **Nasce marcada com a senha inicial, como a do secretário.** Sem a
  /// marcação, o presidente ficava de fora da troca obrigatória e seguia com
  /// a senha que é o próprio WhatsApp — número que circula no grupo do clube.
  /// Era a exceção justamente de quem pode mais: conceder acesso, encerrar o
  /// ano, cadastrar associado.
  Future<Result<void>> signUpWithPassword({
    required String username,
    required String password,
  }) => guard(() async {
    try {
      await _client.auth.signUp(
        email: _asEmail(username),
        password: password,
        data: const {initialPasswordFlag: true},
      );
    } catch (error) {
      throw mapSupabaseError(error);
    }
  });

  /// Login de quem está usando o sistema — o WhatsApp, sem o domínio técnico.
  /// É contra ele que a senha nova é comparada.
  String? get currentLogin {
    final email = _client.auth.currentUser?.email;
    if (email == null) return null;
    return email.split('@').first;
  }

  /// `true` enquanto a senha for a inicial.
  ///
  /// Vem do provedor de autenticação, não de tabela nossa: é ele que sabe se a
  /// senha mudou, e assim a marcação acompanha a conta mesmo se o vínculo com
  /// o clube for refeito.
  bool get mustChangePassword =>
      _client.auth.currentUser?.userMetadata?[initialPasswordFlag] == true;

  /// Liga a conta do Google à conta que já existe.
  ///
  /// Não cria conta nova: acrescenta uma forma de entrar à mesma. É o que
  /// preserva o vínculo com o clube — `club_access` aponta para um
  /// identificador só, e uma conta Google separada deixaria a pessoa dentro do
  /// sistema sem clube nenhum.
  ///
  /// Na web isto sai da página e volta depois da autorização; quem termina a
  /// configuração é [finishGoogleSetup], no retorno.
  Future<Result<void>> linkGoogle() => guard(() async {
    try {
      await _client.auth.linkIdentity(
        OAuthProvider.google,
        redirectTo: _returnUrl,
      );
    } catch (error) {
      throw mapSupabaseError(error);
    }
  });

  /// Fecha a configuração por Google: aposenta a senha inicial e apaga a
  /// marcação.
  ///
  /// **A senha precisa sair de circulação.** Ligar o Google não invalida a
  /// senha antiga, e ela é o WhatsApp da pessoa — número que meio clube
  /// conhece. Sem esta troca, escolher Google seria a porta de fuga da regra
  /// que obriga a abandonar a senha inicial.
  ///
  /// A senha nova é aleatória e ninguém a conhece, nem precisa: a pessoa
  /// escolheu entrar pelo Google. Se um dia quiser voltar a usar senha, o
  /// caminho é a outra pessoa do clube recriar o acesso.
  Future<Result<void>> finishGoogleSetup() => guard(() async {
    try {
      await _client.auth.updateUser(
        UserAttributes(
          password: _randomPassword(),
          data: const {initialPasswordFlag: false},
        ),
      );
    } catch (error) {
      throw mapSupabaseError(error);
    }
  });

  /// Troca a **própria** senha e apaga a marcação.
  ///
  /// Trocar a senha de outra pessoa exigiria privilégio administrativo; a
  /// própria, não — por isso este caminho funciona direto do aplicativo, sem
  /// função de borda.
  Future<Result<void>> changeOwnPassword(String password) => guard(() async {
    try {
      await _client.auth.updateUser(
        UserAttributes(
          password: password,
          data: const {initialPasswordFlag: false},
        ),
      );
    } catch (error) {
      throw mapSupabaseError(error);
    }
  });

  Future<Result<void>> signOut() => guard(() async {
    try {
      await _client.auth.signOut();
    } catch (error) {
      throw mapSupabaseError(error);
    }
  });

  /// Apaga a conta que o Google criou sem querer, liberando o Gmail.
  ///
  /// Só funciona para conta sem vínculo com clube — a trava está na função do
  /// banco, não aqui. Sem esta chamada, a conta órfã continuaria dona da
  /// identidade Google, e o "Usar a minha conta Google" da tela de primeiro
  /// acesso seria recusado depois. Ver `0009_delete_orphan_account.sql`.
  Future<Result<void>> deleteOrphanAccount() => guard(() async {
    try {
      await _client.rpc<void>('delete_orphan_account');
    } catch (error) {
      throw mapSupabaseError(error);
    }
  });

  /// Transforma o login em endereço técnico.
  ///
  /// O login é o **WhatsApp** da pessoa: único no país, e ela sabe de cor —
  /// não há nada para inventar nem anotar. Como cada um digita o número de um
  /// jeito, só os dígitos entram: `(69) 99999-0002` e `69999990002` são a
  /// mesma conta.
  ///
  /// Endereço já em forma de e-mail passa direto: é o caso de quem entrou pelo
  /// Google.
  ///
  /// Endereço para onde o Google devolve a pessoa depois da autorização — a
  /// origem de onde ela saiu.
  ///
  /// **Sem isto, o retorno é a `Site URL` do projeto Supabase**, que aponta
  /// para produção: autorizar em `localhost` terminaria no aplicativo
  /// publicado, com a sessão aberta no lugar errado. É a origem, e não a URL
  /// inteira, porque quem decide a tela do retorno é o roteador — ele lê a
  /// sessão e a marcação de senha inicial.
  ///
  /// O endereço precisa constar em **Authentication → URL Configuration →
  /// Redirect URLs**; endereço fora da lista é ignorado em silêncio e cai na
  /// `Site URL` de novo (ver `supabase/SETUP.md`).
  ///
  /// `null` fora da web: só lá existe origem. Em teste na máquina virtual
  /// `Uri.base` é um caminho de arquivo, e `origin` lança — por isso o teste
  /// informa a origem pelo construtor.
  String? get _returnUrl => _origin ?? (kIsWeb ? Uri.base.origin : null);

  /// Senha que ninguém precisa saber, usada para aposentar a inicial de quem
  /// passou a entrar pelo Google.
  String _randomPassword() {
    const alphabet =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final random = Random.secure();
    return List.generate(
      40,
      (_) => alphabet[random.nextInt(alphabet.length)],
    ).join();
  }

  String _asEmail(String login) => emailFor(login);

  /// Endereço técnico de um login, disponível para quem precisa montá-lo fora
  /// desta classe — hoje o cadastro do clube, que manda o e-mail do secretário
  /// para o banco criar a conta dele na mesma transação.
  ///
  /// É estático de propósito: a regra de como o login vira endereço mora num
  /// lugar só, e não em cada chamador.
  static String emailFor(String login) {
    if (login.contains('@')) return login;
    final digits = Fmt.digits(login);
    final identifier = digits.length >= 10 ? digits : login.trim();
    return '$identifier@$usernameDomain';
  }
}
