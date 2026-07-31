import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';

/// Cria a conta de quem está cadastrando o clube e abre a sessão dele.
typedef SignUpWithPassword =
    Future<Result<void>> Function({
      required String username,
      required String password,
    });

/// Encerra a sessão.
typedef SignOut = Future<Result<void>> Function();

/// Apaga a **própria** conta, e só se ela não estiver ligada a clube nenhum —
/// a trava mora no banco, em `delete_orphan_account`.
typedef DeleteOrphanAccount = Future<Result<void>> Function();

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
/// São **dois** passos, e a razão de isto ser um caso de uso é a ordem entre
/// eles:
///
/// 1. **conta do presidente**, que abre a sessão — sem ela o banco recusa o
///    cadastro, porque é a sessão que diz a quem dar o acesso;
/// 2. **o clube**, numa transação que cria os dois associados, os dois
///    vínculos **e a conta do secretário** — ver
///    `0013_secretary_account_in_transaction.sql`.
///
/// A conta do secretário nasce no passo 2, e não antes: dentro da transação,
/// ela não pode existir sem o clube. Era a última peça que ficava para trás
/// quando o cadastro falhava, ocupando o número dele e barrando a tentativa
/// seguinte.
///
/// **O passo 1 não retoma conta que já existe, e isso é deliberado.** A senha
/// inicial é o próprio WhatsApp — número que meio clube conhece. Entrar na
/// conta existente com essa senha, para "continuar um cadastro interrompido",
/// abriria sessão na conta de outra pessoa para quem digitasse o número dela.
/// Número já usado recusa o cadastro; quem já tem acesso entra pela tela
/// inicial.
///
/// **E o passo 1 é desfeito quando o passo 3 falha** — a conta é apagada,
/// não só deslogada.
///
/// Encerrar a sessão não bastaria: a conta continuaria em pé, sem clube, e o
/// número seguiria ocupado. Como número ocupado agora recusa o cadastro, uma
/// queda de rede no meio deixaria a pessoa sem conseguir cadastrar com o
/// próprio WhatsApp — nunca mais. Apagar devolve o número para a próxima
/// tentativa.

class RegisterClub {
  const RegisterClub(
    this._repository,
    this._slugGenerator,
    this._signUp,
    this._signOut,
    this._deleteOrphanAccount,
  );

  final ClubRepository _repository;
  final SlugGenerator _slugGenerator;
  final SignUpWithPassword _signUp;
  final SignOut _signOut;
  final DeleteOrphanAccount _deleteOrphanAccount;

  Future<Result<RegisteredClub>> call(ClubDraft draft) async {
    // A conferência vem **antes de qualquer conta nascer**. Feita depois, cada
    // recusa deixaria para trás uma conta sem clube.
    if (draft.problem case final problem?) {
      return Result<RegisteredClub>.failure(problem);
    }

    final presidentLogin = Fmt.digits(draft.presidentWhatsApp);
    final secretaryLogin = Fmt.digits(draft.secretaryWhatsApp);

    // Conta do presidente. Número já usado recusa aqui, sem tentar entrar na
    // conta que existe: a senha inicial é o próprio número, e essa tentativa
    // abriria sessão na conta de outra pessoa.
    final session = await _signUp(
      username: presidentLogin,
      password: presidentLogin,
    );
    if (session case Failed(:final failure)) {
      return Result<RegisteredClub>.failure(failure);
    }

    // O CNPJ é guardado só com dígitos: a máscara da tela não pode criar dois
    // cadastros para o mesmo clube.
    final normalized = draft.copyWith(cnpj: Fmt.digits(draft.cnpj));

    final club = await _repository.register(
      draft: normalized,
      slug: _slugGenerator(draft.name),
      presidentMemberName: draft.presidentName,
      secretaryMemberName: draft.secretaryName,
      secretaryLogin: secretaryLogin,
    );

    // O cadastro não vingou: a conta aberta no primeiro passo é desfeita.
    //
    // **Apagar, e não só sair.** A conta sem clube ocuparia o número para
    // sempre, e número ocupado recusa o cadastro — a pessoa não conseguiria
    // tentar de novo com o próprio WhatsApp. Quem garante que só a conta certa
    // é apagada é o banco: `delete_orphan_account` recusa conta com vínculo.
    //
    // Apagar antes de sair, porque a exclusão precisa da sessão para se
    // autorizar. Nenhum dos dois resultados é verificado: se falharem, o certo
    // continua sendo devolver a falha do cadastro, que é o que a pessoa
    // precisa ler.
    if (club case Failed()) {
      await _desfazer();
    }

    // O número do secretário já pertence a outra conta — recusa que o banco
    // levanta ao criar a conta dele. Vira falha do campo do secretário, que é
    // onde se corrige; sem isso a recusa parece ser do número do presidente.
    if (club case Failed(failure: AccountTaken())) {
      return const Result<RegisteredClub>.failure(
        ValidationFailure(
          S.secretaryWhatsAppTaken,
          field: ClubDraftFields.secretaryWhatsApp,
        ),
      );
    }

    // Quem diz que o secretário está pronto é o banco, que gravou o vínculo —
    // não a conta criada aqui. Sem isso o cadastro anunciava um acesso que
    // podia não existir.
    return club.map(
      (registration) => RegisteredClub(
        club: registration.club,
        secretaryLogin: registration.secretaryHasAccess ? secretaryLogin : null,
      ),
    );
  }

  /// Apaga a conta do presidente e fecha a sessão.
  ///
  /// É a única conta a desfazer: a do secretário nasce dentro da transação do
  /// clube, e uma transação que falha não deixa nada para trás.
  ///
  /// A ordem é obrigatória — a exclusão precisa da sessão para se autorizar,
  /// então a saída vem por último. Nenhum resultado é verificado: se a limpeza
  /// falhar, o certo continua sendo devolver a falha do cadastro, que é o que
  /// a pessoa precisa ler.
  Future<void> _desfazer() async {
    await _deleteOrphanAccount();
    await _signOut();
  }
}
