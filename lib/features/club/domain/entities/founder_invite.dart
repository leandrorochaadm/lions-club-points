import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';

part 'founder_invite.freezed.dart';

/// O convite de fundador que a conta em sessão tem em mãos — ou a ausência
/// dele.
///
/// **Existe como entidade, e não como `bool` solto, porque a decisão é de
/// domínio.** "Pode cadastrar clube" é afirmação que continuaria verdadeira no
/// papel: só funda clube quem recebeu um convite de fundador, reivindicou-o e
/// ainda não fundou nada com ele. A tela **pergunta** — nunca decide.
///
/// **Não carrega o cargo, de propósito.** Ele já foi escolhido no aceite e o
/// banco o lê da própria linha do convite na hora de cadastrar; nenhuma tela o
/// exibe. Campo sem consumidor é campo que alguém preenche errado sem ninguém
/// notar — ele entra quando existir a tela que diga "você vai entrar como
/// secretário".
///
/// **Isto informa, não autoriza.** Quem recusa o cadastro é o banco, em
/// `register_club`. Esta entidade existe para o aplicativo parar de oferecer o
/// caminho a quem não pode segui-lo — a pessoa que preenchia sete campos para
/// só então tomar a recusa.
@freezed
abstract class FounderInvite with _$FounderInvite {
  const factory FounderInvite({
    /// `false` quando a conta não reivindicou convite de fundador nenhum, e
    /// também quando o que ela reivindicou já fundou o seu clube.
    required bool pending,
  }) = _FounderInvite;

  const FounderInvite._();

  /// Decide se há convite de fundador pendente entre os convites que a conta
  /// da sessão reivindicou.
  ///
  /// Pendente = fundador, não revogado e ainda sem clube fundado. Não confere
  /// `claimedBy`: a lista já é a de "reivindicados por mim".
  factory FounderInvite.from(Iterable<ClubInvite> claimed) => FounderInvite(pending: pendingOf(claimed) != null);

  /// O primeiro convite de fundador pendente entre os reivindicados, ou `null`.
  ///
  /// É o que o cadastro do clube precisa em mãos (cargo e contato), e não só o
  /// "sim/não" de [FounderInvite.from].
  static ClubInvite? pendingOf(Iterable<ClubInvite> claimed) {
    for (final invite in claimed) {
      if (invite.kind == InviteKind.founder && !invite.isRevoked && invite.clubId == null) return invite;
    }
    return null;
  }

  /// A ausência de convite.
  ///
  /// Nomeada porque a tela precisa de um objeto para perguntar: `null` não
  /// responde pergunta nenhuma, e obrigaria cada chamador a lembrar o que
  /// fazer com ele.
  static const FounderInvite none = FounderInvite(pending: false);

  /// A pergunta que a tela de cadastro e a tela de conta sem clube fazem.
  bool get canRegisterClub => pending;
}
