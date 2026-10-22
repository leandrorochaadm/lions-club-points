import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';

part 'club_invite.freezed.dart';

/// Convite cru, como está no PocketBase (`club_invite` + `club_invite_contact`).
///
/// É a base do preview, do aceite, do cadastro e da emissão.
@freezed
abstract class ClubInvite with _$ClubInvite {
  const factory ClubInvite({
    /// Sempre no formato `LIONS-XXXXXX`; o id do registro é [recordId].
    required String code,
    required InviteKind kind,
    ClubRole? role,

    /// No convite parceiro, o clube de destino; no de fundador, o clube
    /// **fundado com ele** (id e nome). A camada de dados preenche os dois pela
    /// relação `club.founder_invite`. Nulos enquanto o fundador não cadastrou
    /// o clube.
    String? clubId,
    String? clubName,
    DateTime? expiresAt,
    DateTime? revokedAt,
    DateTime? claimedAt,
    String? claimedBy,

    /// Vêm de `club_invite_contact` e só chegam a quem pode lê-la; nulos no
    /// preview anônimo.
    String? firstName,
    String? lastName,
    String? whatsApp,
    String? note,
    required DateTime createdAt,
  }) = _ClubInvite;

  const ClubInvite._();

  /// Id do registro no PocketBase.
  String get recordId => InviteCode.toRecordId(code);

  bool get isRevoked => revokedAt != null;

  /// Olha só `claimedAt`, o campo que a API Rule usa para "reivindicado".
  bool get isClaimed => claimedAt != null;

  /// Vencido já no instante exato; sem prazo, nunca vence.
  bool isExpired(DateTime now) => expiresAt != null && !expiresAt!.isAfter(now);
}
