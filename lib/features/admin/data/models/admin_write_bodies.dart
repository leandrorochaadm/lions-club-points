import 'package:lions_club_points/core/data/pb_date.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';

/// Corpos das escritas do admin. Só traduz; não decide nada.
///
/// O convite parceiro usa `ClubRegistrationBodies.partnerInvite`.
abstract final class AdminWriteBodies {
  /// Sem `role`, `club`, `club_name`, `claimed_*` nem `revoked_at`.
  ///
  /// Prazo nulo lança [ArgumentError].
  static Map<String, dynamic> founderInvite(ClubInvite invite, {required String createdBy}) {
    final expiresAt = invite.expiresAt;
    if (expiresAt == null) throw ArgumentError.notNull('expiresAt');
    return {
      PbFields.id: invite.recordId,
      PbFields.kind: InviteKind.founder.apiValue,
      PbFields.note: invite.note ?? '',
      PbFields.expiresAt: PbDate.instant(expiresAt),
      PbFields.createdBy: createdBy,
    };
  }

  /// `club` e `role` vão como chaves do `PbUpsert`.
  static Map<String, dynamic> accessFields({
    required String memberId,
    required String authUserId,
    required String createdBy,
  }) => {
    PbFields.member: memberId,
    PbFields.user: authUserId,
    PbFields.createdBy: createdBy,
  };
}
