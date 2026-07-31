import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';

part 'partner_invite.freezed.dart';

/// O convite do **outro** dirigente do clube, visto de dentro.
///
/// É o que o fundador copia e manda no WhatsApp, e o que a tela de acessos
/// mostra enquanto ninguém o aceita. Substitui o "conceder acesso" que criava a
/// conta na hora com o número do secretário como senha: agora quem aceita
/// escolhe a própria senha, e ninguém precisa comunicar credencial a ninguém.
@freezed
abstract class PartnerInvite with _$PartnerInvite {
  const factory PartnerInvite({
    required String code,
    required ClubRole role,
    DateTime? expiresAt,
    DateTime? claimedAt,
  }) = _PartnerInvite;

  const PartnerInvite._();

  /// `true` enquanto o convite estiver vencido.
  ///
  /// [now] entra por parâmetro para que o teste não dependa do relógio — a
  /// mesma escolha de `LionsYear.fromDate`.
  bool isExpired(DateTime now) =>
      expiresAt != null && !expiresAt!.isAfter(now) && claimedAt == null;

  /// `true` quando ainda há alguém para aceitar: emitido, no prazo, e sem dono.
  ///
  /// A distinção importa na tela: convite vencido pede "emita outro", e não
  /// "aguardando o aceite" — que seria falso, porque ninguém mais consegue
  /// aceitá-lo.
  bool isPending(DateTime now) => claimedAt == null && !isExpired(now);
}
