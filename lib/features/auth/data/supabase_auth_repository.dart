import 'package:lions_club_points/core/error/error_mapper.dart';
import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Implementação antiga sobre o Supabase Auth.
///
/// Legado da migração, mantido para `auth_repository_test.dart`; nada em
/// produção a usa.
/// Legado da migração: nada em produção usa; fica enquanto testes antigos dependem disto.
class SupabaseAuthRepository implements AuthRepository {
  const SupabaseAuthRepository(this._client);

  final SupabaseClient _client;

  @override
  Object? get currentSession => _client.auth.currentSession;

  @override
  bool get isAdmin => false;

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  Stream<void> get changes => _client.auth.onAuthStateChange;

  @override
  Future<Result<void>> signInWithPassword({
    required String username,
    required String password,
  }) => guard(() async {
    try {
      await _client.auth.signInWithPassword(
        email: AuthRepository.emailFor(username),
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
  @override
  Future<Result<void>> signUpWithPassword({
    required String username,
    required String password,
  }) => guard(() async {
    try {
      await _client.auth.signUp(email: AuthRepository.emailFor(username), password: password);
    } catch (error) {
      throw mapSupabaseError(error);
    }
  });

  /// Login de quem está usando o sistema — o WhatsApp, sem o domínio técnico.
  /// É contra ele que a senha nova é comparada.
  @override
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
  @override
  bool get mustChangePassword => _client.auth.currentUser?.userMetadata?[AuthRepository.initialPasswordFlag] == true;

  /// `true` depois que o dirigente confirmou o aviso do ranking.
  @override
  bool get sawOfficerNotice => _client.auth.currentUser?.userMetadata?[AuthRepository.officerNoticeFlag] == true;

  /// Guarda que o aviso foi lido e confirmado.
  ///
  /// Falhar aqui é barato de propósito: o aviso simplesmente reaparece no
  /// próximo acesso. Por isso quem chama não interrompe o usuário com a falha —
  /// travar a entrada no sistema por causa de um aviso já lido seria pior do
  /// que mostrá-lo duas vezes.
  @override
  Future<Result<void>> markOfficerNoticeSeen() => guard(() async {
    try {
      await _client.auth.updateUser(
        UserAttributes(data: const {AuthRepository.officerNoticeFlag: true}),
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
  @override
  Future<Result<void>> changeOwnPassword(String password) => guard(() async {
    try {
      await _client.auth.updateUser(
        UserAttributes(
          password: password,
          data: const {AuthRepository.initialPasswordFlag: false},
        ),
      );
    } catch (error) {
      throw mapSupabaseError(error);
    }
  });

  @override
  Future<Result<void>> signOut() => guard(() async {
    try {
      await _client.auth.signOut();
    } catch (error) {
      throw mapSupabaseError(error);
    }
  });
}
