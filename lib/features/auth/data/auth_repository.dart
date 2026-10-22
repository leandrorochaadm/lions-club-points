import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/auth/data/supabase_auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

/// Entrada no sistema.
///
/// Só existem contas para as duas pessoas do clube e para o administrador da
/// plataforma. O associado **não** é usuário: não se cadastra, não tem senha e
/// nunca autentica.
///
/// Uma única forma de entrar, pelo PocketBase: usuário e senha
/// administrados pelo próprio clube. **O sistema não envia e-mails** — não há
/// recuperação de senha por link, e é por isso que a redefinição passa pela
/// outra pessoa do clube.
abstract interface class AuthRepository {
  /// Legado da migração: nada em produção usa; fica enquanto testes antigos dependem disto.
  factory AuthRepository(SupabaseClient client) = SupabaseAuthRepository;

  /// Domínio interno usado para transformar o nome de usuário escolhido pelo
  /// clube num e-mail, formato que o provedor de autenticação exige.
  ///
  /// Nunca recebe mensagem: é endereço técnico, não caixa de correio. Fica
  /// aqui, na camada de dados, porque é detalhe do provedor de autenticação e
  /// não uma regra do clube.
  ///
  /// **`.invalid`, e não `.local`.** O `.invalid` é reservado pela RFC 2606:
  /// passa na validação de formato e nunca terá dono, então nenhuma mensagem
  /// chega a alguém por engano.
  static const String usernameDomain = 'clube.invalid';

  /// Legado da migração: nada em produção usa; fica enquanto testes antigos dependem disto.
  static const String initialPasswordFlag = 'senha_inicial';

  /// Legado da migração: nada em produção usa; fica enquanto testes antigos dependem disto.
  static const String officerNoticeFlag = 'aviso_dirigente_lido';

  /// Endereço técnico de um login, disponível para quem precisa montá-lo fora
  /// desta classe.
  ///
  /// O login é o **WhatsApp** da pessoa: único no país, e ela sabe de cor —
  /// não há nada para inventar nem anotar. Como cada um digita o número de um
  /// jeito, só os dígitos entram: `(69) 99999-0002` e `69999990002` são a
  /// mesma conta.
  ///
  /// É estático de propósito: a regra de como o login vira endereço mora num
  /// lugar só, e não em cada chamador.
  static String emailFor(String login) {
    if (login.contains('@')) return login;
    final digits = Fmt.digits(login);
    final identifier = digits.length >= 10 ? digits : login.trim();
    return '$identifier@$usernameDomain';
  }

  /// Não nulo enquanto houver sessão válida. O tipo é aberto só para os fakes
  /// antigos.
  Object? get currentSession;

  String? get currentUserId;

  /// Login de quem está usando o sistema — o WhatsApp, sem o domínio técnico.
  /// É contra ele que a senha nova é comparada.
  String? get currentLogin;

  /// `true` quando a sessão é a do administrador da plataforma.
  bool get isAdmin;

  /// `true` enquanto a senha for a inicial (marcada na conta).
  bool get mustChangePassword;

  /// `true` depois que o dirigente confirmou o aviso do ranking.
  ///
  /// **Na conta, e não no aparelho.** O clube troca de celular, limpa o
  /// navegador e entra do computador da secretaria; guardar isso localmente
  /// faria o aviso voltar como se fosse a primeira vez.
  bool get sawOfficerNotice;

  /// Emite a cada entrada, saída e atualização do próprio registro — é o que
  /// faz o roteador reagir. O valor não importa.
  Stream<void> get changes;

  Future<Result<void>> signInWithPassword({
    required String username,
    required String password,
  });

  /// Cria a conta de quem está aceitando um convite, e abre a sessão dela.
  ///
  /// Não marca a senha como inicial: ela é escolhida pelo próprio dono, com
  /// confirmação. A marcação só existe na redefinição feita pelo colega.
  Future<Result<void>> signUpWithPassword({
    required String username,
    required String password,
  });

  /// Troca a **própria** senha e apaga a marcação.
  Future<Result<void>> changeOwnPassword(String password);

  /// Guarda que o aviso foi lido e confirmado.
  ///
  /// Falhar aqui é barato de propósito: o aviso simplesmente reaparece no
  /// próximo acesso, então quem chama não interrompe o usuário com a falha.
  Future<Result<void>> markOfficerNoticeSeen();

  Future<Result<void>> signOut();
}
