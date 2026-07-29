import 'package:lions_club_points/core/error/error_mapper.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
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

  Future<Result<void>> signInWithGoogle() => guard(() async {
    try {
      await _client.auth.signInWithOAuth(OAuthProvider.google);
    } catch (error) {
      throw mapSupabaseError(error);
    }
  });

  /// Cria a conta de quem está cadastrando o clube.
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

  Future<Result<void>> signOut() => guard(() async {
    try {
      await _client.auth.signOut();
    } catch (error) {
      throw mapSupabaseError(error);
    }
  });

  /// Nome de usuário já em forma de e-mail passa direto: é o caso de quem
  /// entrou pelo Google.
  String _asEmail(String username) =>
      username.contains('@') ? username : '$username@$usernameDomain';
}
