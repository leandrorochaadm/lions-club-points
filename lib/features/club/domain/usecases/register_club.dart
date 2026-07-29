import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';
import 'package:lions_club_points/features/club/domain/usecases/grant_access.dart';

/// Cria a conta de quem está cadastrando o clube e abre a sessão dele.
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

/// O que o cadastro deixou pronto, para a tela poder avisar o secretário.
class RegisteredClub {
  const RegisteredClub({required this.club, this.secretaryLogin});

  final Club club;

  /// WhatsApp com que o secretário entra — e que também é a senha inicial
  /// dele. Nulo quando a conta não pôde ser criada (número já usado por outra
  /// conta, por exemplo); nesse caso o presidente concede o acesso depois,
  /// pela tela de acessos.
  final String? secretaryLogin;

  bool get secretaryIsReady => secretaryLogin != null;
}

/// Cadastra o clube e deixa as duas pessoas prontas para entrar.
///
/// Sem aprovação de ninguém e **sem inventar credencial**: o login de cada um
/// é o próprio WhatsApp, que o formulário já pede. A senha inicial é o mesmo
/// número, e a troca é obrigatória no primeiro acesso — ver
/// `PasswordPolicy`.
///
/// A ordem importa e é a razão de isto ser um caso de uso, e não três chamadas
/// na tela:
///
/// 1. **conta do presidente**, que abre a sessão — sem ela o banco recusa o
///    cadastro, porque é a sessão que diz a quem dar o acesso;
/// 2. **conta do secretário**, criada por fora para não derrubar a sessão
///    recém-aberta;
/// 3. **o clube**, numa transação que cria os dois associados e os dois
///    vínculos.
///
/// O passo 2 pode falhar sem levar o cadastro junto: um número já usado por
/// outra conta não é motivo para o clube não existir.
class RegisterClub {
  const RegisterClub(
    this._repository,
    this._slugGenerator,
    this._signUp,
    this._signIn,
    this._createAccountFor,
  );

  final ClubRepository _repository;
  final SlugGenerator _slugGenerator;
  final SignUpWithPassword _signUp;
  final SignInWithPassword _signIn;
  final CreateAccountFor _createAccountFor;

  Future<Result<RegisteredClub>> call(ClubDraft draft) async {
    final presidentLogin = Fmt.digits(draft.presidentWhatsApp);
    final secretaryLogin = Fmt.digits(draft.secretaryWhatsApp);

    final session = await _openSession(presidentLogin);
    if (session case Failed(:final failure)) {
      return Result<RegisteredClub>.failure(failure);
    }

    // A conta do secretário nasce agora para ele já poder entrar. Se o número
    // dele for igual ao do presidente — clube pequeno em que uma pessoa
    // acumula os dois cargos —, não há segunda conta a criar.
    final secretaryAccount =
        secretaryLogin.isEmpty || secretaryLogin == presidentLogin
        ? null
        : (await _createAccountFor(
            username: secretaryLogin,
            password: secretaryLogin,
          )).valueOrNull;

    // O CNPJ é guardado só com dígitos: a máscara da tela não pode criar dois
    // cadastros para o mesmo clube.
    final normalized = draft.copyWith(cnpj: Fmt.digits(draft.cnpj));

    final club = await _repository.register(
      draft: normalized,
      slug: _slugGenerator(draft.name),
      presidentMemberName: draft.presidentName,
      secretaryMemberName: draft.secretaryName,
      secretaryAuthUserId: secretaryAccount,
    );

    return club.map(
      (club) => RegisteredClub(
        club: club,
        secretaryLogin: secretaryAccount == null ? null : secretaryLogin,
      ),
    );
  }

  /// Abre a sessão do presidente, criando a conta se ainda não existir.
  Future<Result<void>> _openSession(String login) async {
    final created = await _signUp(username: login, password: login);
    if (created is! Failed) return created;

    // A conta pode já existir de uma tentativa anterior que parou no CNPJ
    // digitado errado. Entrar com ela é o certo; recusar obrigaria a pessoa a
    // usar outro número para corrigir um erro de digitação.
    return _signIn(username: login, password: login);
  }
}
