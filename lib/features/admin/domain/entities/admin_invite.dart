import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite_status.dart';

part 'admin_invite.freezed.dart';

/// Um convite de fundação, como o administrador da plataforma o vê.
///
/// **Não confundir com `FounderInvite`**, de `features/club/`: aquele responde
/// "esta conta pode cadastrar clube?" sobre quem está em sessão, e é um
/// booleano com nome. Este é a **linha emitida** — código, para quem foi, prazo
/// e em que pé está. São perguntas diferentes, feitas por gente diferente.
///
/// O estado é calculado aqui, e não trazido pronto do banco, porque é regra:
/// "convite vencido" continuaria verdadeiro no papel, e um teste dele faz
/// sentido sem widget e sem Supabase.
@freezed
abstract class AdminInvite with _$AdminInvite {
  const factory AdminInvite({
    /// `LIONS-XXXXXX`.
    required String code,

    /// Para quem o convite foi emitido, em texto livre: "Lions Ji-Paraná —
    /// falei com o Carlos". Nulo quando não se anotou nada.
    ///
    /// É o que torna a lista utilizável: sem anotação, trinta convites são
    /// trinta códigos anônimos.
    String? note,
    DateTime? createdAt,
    DateTime? expiresAt,
    DateTime? revokedAt,
    DateTime? claimedAt,

    /// Preenchido quando o convite já fundou o seu clube — o carimbo que
    /// `register_club` grava, e que impede o mesmo convite de fundar um
    /// segundo.
    String? clubId,

    /// Nome do clube fundado, para a lista dizer o que aconteceu com o convite
    /// em vez de só "usado".
    String? clubName,

    /// Nome de quem reivindicou o convite, quando alguém o fez.
    String? personName,
  }) = _AdminInvite;

  const AdminInvite._();

  /// O estado do convite em [now].
  ///
  /// **A ordem das verificações é a regra**, e cada troca de linha muda o que a
  /// tela mostra:
  ///
  /// 1. cancelado vence tudo — inclusive um convite que já fora aceito;
  /// 2. fundou vence aceito — os dois têm `claimedAt`, e o que interessa
  ///    saber é que o clube existe;
  /// 3. aceito vence vencido — quem reivindicou o convite **não** perde o
  ///    direito de cadastrar o clube quando o prazo passa: o prazo é para
  ///    aceitar, e ele já aceitou.
  ///
  /// [now] entra por parâmetro, e não sai de `DateTime.now()`, pela mesma razão
  /// de `PartnerInvite.isExpired` e de `LionsYear.fromDate`: é o que permite ao
  /// teste percorrer os cinco estados sem depender do relógio.
  AdminInviteStatus statusAt(DateTime now) {
    if (revokedAt != null) return AdminInviteStatus.revoked;
    if (clubId != null) return AdminInviteStatus.founded;
    if (claimedAt != null) return AdminInviteStatus.claimed;
    if (expiresAt != null && !expiresAt!.isAfter(now)) {
      return AdminInviteStatus.expired;
    }
    return AdminInviteStatus.pending;
  }

  /// Só o pendente ainda funciona — é o único que vale a pena copiar e mandar.
  bool canCopy(DateTime now) => statusAt(now) == AdminInviteStatus.pending;

  /// Só o pendente pode ser cancelado.
  ///
  /// O aceito fica de fora **de propósito**, e o banco recusaria de qualquer
  /// forma: quem o reivindicou pode estar no meio do cadastro do clube, e
  /// cancelá-lo o deixaria com uma conta em pé e sem caminho de volta.
  bool canRevoke(DateTime now) => statusAt(now) == AdminInviteStatus.pending;
}
