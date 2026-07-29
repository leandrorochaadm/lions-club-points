import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';

/// Cria a conta de quem está cadastrando o clube.
///
/// Porta, e não a classe de autenticação: o domínio não conhece o provedor de
/// login. Quem liga uma coisa na outra é o provider.
typedef SignUpWithPassword =
    Future<Result<void>> Function({
      required String username,
      required String password,
    });

/// Entra com uma conta que já existe.
typedef SignInWithPassword =
    Future<Result<void>> Function({
      required String username,
      required String password,
    });

/// Cadastra o clube e já deixa quem preencheu como presidente.
///
/// Sem aprovação de ninguém: o clube é criado imediatamente e o acesso é
/// liberado na hora.
///
/// São dois passos, nesta ordem: **primeiro a conta, depois o clube**. O
/// cadastro do clube exige sessão — é ela que diz a quem dar o acesso —, e
/// sem conta o clube nasceria órfão, inalcançável e ocupando o CNPJ.
class RegisterClub {
  const RegisterClub(
    this._repository,
    this._slugGenerator,
    this._signUp,
    this._signIn,
  );

  final ClubRepository _repository;
  final SlugGenerator _slugGenerator;
  final SignUpWithPassword _signUp;
  final SignInWithPassword _signIn;

  Future<Result<Club>> call(
    ClubDraft draft, {
    required String username,
    required String password,
  }) async {
    final account = await _signUp(username: username, password: password);

    if (account case Failed()) {
      // A conta pode já existir de uma tentativa anterior que criou o acesso e
      // parou no cadastro do clube — CNPJ digitado errado, por exemplo. Entrar
      // com ela é o certo; recusar obrigaria a pessoa a inventar outro usuário
      // para corrigir um erro de digitação.
      final session = await _signIn(username: username, password: password);
      if (session case Failed(:final failure)) {
        return Result<Club>.failure(failure);
      }
    }

    // O CNPJ é guardado só com dígitos: a máscara da tela não pode criar dois
    // cadastros para o mesmo clube.
    final normalized = draft.copyWith(cnpj: Fmt.digits(draft.cnpj));

    return _repository.register(
      draft: normalized,
      slug: _slugGenerator(draft.name),
      // O presidente do cadastro vira o primeiro associado da lista e sai do
      // ranking do ano — é ele quem passa a lançar.
      presidentMemberName: draft.presidentName,
    );
  }
}
