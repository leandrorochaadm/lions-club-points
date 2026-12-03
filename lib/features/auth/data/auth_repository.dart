import 'package:lions_club_points/core/error/error_mapper.dart';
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
/// Uma única forma de entrar, pelo Supabase Auth: usuário e senha
/// administrados pelo próprio clube. **O sistema não envia e-mails** — não há
/// recuperação de senha por link, e é por isso que a redefinição passa pela
/// outra pessoa do clube.
class AuthRepository {
  const AuthRepository(this._client);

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

  /// Chave gravada quando o dirigente já leu, e confirmou, o aviso de que não
  /// pontua no ano do mandato.
  ///
  /// **Na conta, e não no aparelho.** O clube troca de celular, limpa o
  /// navegador e entra do computador da secretaria; guardar isso localmente
  /// faria o aviso voltar como se fosse a primeira vez, o que se lê como
  /// defeito. Vai junto de [initialPasswordFlag], no mesmo lugar e pelo mesmo
  /// motivo: acompanha a conta, sem tabela nossa e sem política de RLS nova.
  static const String officerNoticeFlag = 'aviso_dirigente_lido';

  /// Key in the account's `app_metadata` that marks the platform admin.
  ///
  /// Written only by the database (`0020`, from `platform_admin`); the user
  /// cannot change `app_metadata`.
  static const String platformAdminClaim = 'platform_admin';

  /// Key in the account's `app_metadata` that marks a member.
  ///
  /// Written only by the database (`0026`, from `member_access`); mirrored there
  /// by `c_member_claim`.
  static const String memberClaim = 'member';

  final SupabaseClient _client;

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

  /// Cria a conta de quem está aceitando um convite, e abre a sessão dela.
  ///
  /// **Não marca `senha_inicial`, e essa é a mudança.** A marcação existia
  /// porque a conta nascia com uma senha que terceiros conheciam — o WhatsApp
  /// da pessoa —, e a troca obrigatória era o que pagava esse preço. Aqui a
  /// senha é escolhida pelo próprio dono, com confirmação: não há senha fraca
  /// a aposentar, e obrigar a trocá-la logo depois de escolhê-la seria pedir
  /// duas senhas a quem acabou de inventar uma.
  ///
  /// A marcação **continua existindo** no sistema, servindo a um caminho só: a
  /// redefinição por `reset_club_access`, em que a senha volta a ser o número.
  Future<Result<void>> signUpWithPassword({
    required String username,
    required String password,
  }) => guard(() async {
    try {
      await _client.auth.signUp(email: _asEmail(username), password: password);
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
  bool get mustChangePassword => _client.auth.currentUser?.userMetadata?[initialPasswordFlag] == true;

  /// `true` when the account administers the platform; `false` otherwise,
  /// including when the flag is missing.
  ///
  /// Comes with the account at sign-in, so picking the landing screen needs no
  /// extra request. It only picks the screen: every admin function is still
  /// guarded by `is_platform_admin()` in the database.
  bool get isPlatformAdmin => _client.auth.currentUser?.appMetadata[platformAdminClaim] == true;

  // REQ-001
  /// `true` when the account belongs to a member; `false` otherwise, including
  /// when signed out.
  ///
  /// It only picks the screen: reading the data is still guarded by RLS and
  /// `my_member_access()` in the database.
  bool get isMember => _client.auth.currentUser?.appMetadata[memberClaim] == true;

  /// `true` depois que o dirigente confirmou o aviso do ranking.
  bool get sawOfficerNotice => _client.auth.currentUser?.userMetadata?[officerNoticeFlag] == true;

  /// Guarda que o aviso foi lido e confirmado.
  ///
  /// Falhar aqui é barato de propósito: o aviso simplesmente reaparece no
  /// próximo acesso. Por isso quem chama não interrompe o usuário com a falha —
  /// travar a entrada no sistema por causa de um aviso já lido seria pior do
  /// que mostrá-lo duas vezes.
  Future<Result<void>> markOfficerNoticeSeen() => guard(() async {
    try {
      await _client.auth.updateUser(
        UserAttributes(data: const {officerNoticeFlag: true}),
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

  /// Transforma o login em endereço técnico.
  ///
  /// O login é o **WhatsApp** da pessoa: único no país, e ela sabe de cor —
  /// não há nada para inventar nem anotar. Como cada um digita o número de um
  /// jeito, só os dígitos entram: `(69) 99999-0002` e `69999990002` são a
  /// mesma conta.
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
