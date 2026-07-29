import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';

/// Cria a conta de outra pessoa e devolve o identificador dela.
///
/// Porta, e não a classe de autenticação: o domínio não conhece o provedor de
/// login. Quem liga uma coisa na outra é o provider.
typedef CreateAccountFor =
    Future<Result<String>> Function({
      required String username,
      required String password,
    });

/// Concede acesso ao clube a uma pessoa que ainda não tem conta.
///
/// É o caminho do secretário — quem mais usa o sistema — e o da virada de
/// diretoria quando entra alguém novo. São dois passos, nesta ordem:
///
/// 1. **criar a conta**, porque `club_access` aponta para ela;
/// 2. **vincular** ao associado escolhido, o que o banco transforma em mandato
///    do ano em andamento.
///
/// A consequência que a tela precisa avisar **antes** de confirmar: o associado
/// escolhido sai do ranking e não concorre ao prêmio do ano, embora as
/// presenças dele continuem sendo registradas.
class GrantAccess {
  const GrantAccess(this._accesses, this._createAccount);

  final ClubAccessRepository _accesses;
  final CreateAccountFor _createAccount;

  Future<Result<void>> call({
    required String clubId,
    required ClubRole role,
    required String memberId,
    required String username,
    required String password,
  }) async {
    final account = await _createAccount(
      username: username,
      password: password,
    );

    return switch (account) {
      // Usuário já em uso, senha curta demais, sem conexão — a falha sobe
      // como veio, e o vínculo não chega a ser tentado. Um vínculo sem conta
      // deixaria o cargo ocupado por ninguém.
      Failed(:final failure) => Result<void>.failure(failure),
      Success(value: final authUserId) => _accesses.grant(
        clubId: clubId,
        role: role,
        memberId: memberId,
        authUserId: authUserId,
      ),
    };
  }
}
