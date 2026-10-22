import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_status.dart';

part 'invite_preview.freezed.dart';

/// O que se sabe sobre um convite **antes** de qualquer conta ser criada.
///
/// A tela consulta isto para decidir o que mostrar. É o que impede a pessoa de
/// preencher tudo para só então descobrir que não podia — e é por isso que a
/// prévia acontece antes do formulário, e não depois do envio.
///
/// [clubName] e [clubId] só vêm nos estados aproveitáveis ([InviteStatus.valid]
/// e [InviteStatus.claimedByMe]). Não há motivo para dizer de que clube se
/// tratava a quem não vai prosseguir.
@freezed
abstract class InvitePreview with _$InvitePreview {
  const factory InvitePreview({
    required InviteStatus status,
    required InviteKind kind,
    ClubRole? role,
    String? clubName,
    String? clubId,
  }) = _InvitePreview;

  const InvitePreview._();

  /// Calcula o estado do convite a partir do convite cru, sem relógio: [now]
  /// vem por parâmetro.
  ///
  /// Ordem: inexistente ou revogado → `unknown`; reivindicado → `claimedByMe`
  /// (só se [currentUserId] for o dono) ou `claimed`; vencido → `expired`;
  /// senão `valid`. Só `valid` e `claimedByMe` levam kind, cargo e clube. O
  /// "cargo já ocupado" não é conferido: o anônimo não lê acessos.
  factory InvitePreview.from(
    ClubInvite? invite, {
    required String? currentUserId,
    required DateTime now,
  }) {
    InvitePreview refuse(InviteStatus status) => InvitePreview(status: status, kind: InviteKind.whenMissing);
    InvitePreview accept(ClubInvite invite, InviteStatus status) => InvitePreview(
      status: status,
      kind: invite.kind,
      role: invite.role,
      clubId: invite.clubId,
      clubName: invite.clubName,
    );

    if (invite == null || invite.isRevoked) return refuse(InviteStatus.unknown);
    if (invite.isClaimed) {
      final mine = currentUserId != null && invite.claimedBy == currentUserId;
      return mine ? accept(invite, InviteStatus.claimedByMe) : refuse(InviteStatus.claimed);
    }
    if (invite.isExpired(now)) return refuse(InviteStatus.expired);
    return accept(invite, InviteStatus.valid);
  }

  /// `true` quando o formulário pode ser montado.
  ///
  /// **É um só, e não uma negação de `unknown`.** Os quatro estados que não
  /// são [InviteStatus.valid] têm saídas diferentes na tela, mas nenhum deles
  /// permite criar conta — e escrever isso como `status != unknown` já foi o
  /// caminho para deixar passar `expired`.
  bool get canSignUp => status == InviteStatus.valid;

  /// `true` quando quem já aceitou este convite ainda precisa cadastrar o
  /// clube.
  ///
  /// É o que decide para onde o botão "Continuar" leva: sem este campo, a tela
  /// mandaria de volta ao cadastro alguém que já tem clube, ou ao ranking
  /// alguém que ainda não tem nenhum.
  bool get needsClub => kind == InviteKind.founder && clubId == null;

  /// O cargo que a pessoa vai ocupar — quando o convite já o define.
  ///
  /// Nulo só no convite de fundador não aceito, que é exatamente o caso em que
  /// a tela precisa perguntar.
  bool get choosesOwnRole => kind == InviteKind.founder && role == null;
}
