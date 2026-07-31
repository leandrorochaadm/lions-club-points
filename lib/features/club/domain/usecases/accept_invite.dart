import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_preview.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';

/// Cria a conta de quem está aceitando o convite e abre a sessão dela.
typedef SignUpWithPassword =
    Future<Result<void>> Function({
      required String username,
      required String password,
    });

/// O que o aceite deixou pronto, para a tela saber para onde ir.
class AcceptedInvite {
  const AcceptedInvite({required this.needsClub});

  /// `true` quando a pessoa ainda precisa cadastrar o clube — o convite de
  /// fundador. `false` no de parceiro, que já sai vinculado e vai para o
  /// ranking.
  final bool needsClub;
}

/// Aceita um convite: confere, cria a conta e grava o vínculo.
///
/// **É caso de uso porque decide e compõe.** Decide recusando antes de criar
/// conta; compõe duas leituras e duas escritas em dois sistemas diferentes,
/// numa ordem que importa.
///
/// A ordem é esta, e cada passo existe por um motivo:
///
/// 1. `draft.problem` — o que a própria pessoa digitou errado. Vem antes de
///    tudo porque não custa rede e não deixa rastro;
/// 2. `invitePreview` — o convite serve? **Antes do `signUp`**, senão uma conta
///    nasceria para um convite que a pessoa não pode usar, e ela ficaria com um
///    acesso sem clube e sem caminho;
/// 3. `signUp` — a conta, com a senha que ela escolheu;
/// 4. `acceptInvite` — o vínculo, na transação do banco.
///
/// **Sem desfazer, e isto é a decisão central.** Se o passo 4 falhar, a conta
/// do passo 3 fica. Não é resíduo: é uma conta legítima, com senha conhecida
/// pelo dono, e o convite continua não reivindicado. A pessoa entra de novo,
/// abre o mesmo link e retoma. A máquina de desfazer que existia aqui é o que
/// apagou a conta de um usuário real.
class AcceptInvite {
  const AcceptInvite(this._repository, this._signUp);

  final ClubRepository _repository;
  final SignUpWithPassword _signUp;

  Future<Result<AcceptedInvite>> call(InviteSignUp draft) async {
    if (draft.problem case final problem?) {
      return Result<AcceptedInvite>.failure(problem);
    }

    final InvitePreview confirmed;
    switch (await _repository.invitePreview(draft.code)) {
      case Failed(:final failure):
        return Result<AcceptedInvite>.failure(failure);
      case Success(:final value):
        confirmed = value;
    }

    // Vale para os **quatro** estados que não são `valid`, e não só para
    // `unknown`: vencido, já usado e já usado por mim também não criam conta.
    // A tela distingue os quatro para dizer a coisa certa; aqui a consequência
    // é a mesma.
    if (!confirmed.canSignUp) {
      return const Result<AcceptedInvite>.failure(InvalidInvite());
    }

    // No convite de parceiro o cargo vem do convite, e o do rascunho é
    // descartado. O banco faz o mesmo — isto é o espelho em Dart, para que a
    // tela nunca acredite ter escolhido algo que não escolheu.
    final effective = confirmed.role == null
        ? draft
        : draft.copyWith(role: confirmed.role);

    final session = await _signUp(
      username: effective.login,
      password: effective.password,
    );
    if (session case Failed(:final failure)) {
      return Result<AcceptedInvite>.failure(failure);
    }

    final accepted = await _repository.acceptInvite(effective);
    if (accepted case Failed(:final failure)) {
      return Result<AcceptedInvite>.failure(failure);
    }

    return Result<AcceptedInvite>.success(
      AcceptedInvite(needsClub: confirmed.needsClub),
    );
  }
}
