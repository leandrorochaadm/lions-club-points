import 'package:lions_club_points/core/data/pb_date.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/features/activities/data/models/activity_model.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';

/// Corpos dos sub-pedidos do batch do cadastro do clube. Só traduz o plano do
/// domain; não decide nada. O acesso e o associado usam `InviteAcceptanceBodies`.
///
/// Plano malformado (campo obrigatório nulo) lança [ArgumentError].
abstract final class ClubRegistrationBodies {
  /// Sem `blocked_at`: a regra de `club.create` recusa.
  static Map<String, dynamic> club(Club club, {required String founderInviteRecordId}) => {
    PbFields.id: club.id,
    PbFields.name: club.name,
    PbFields.city: club.city,
    PbFields.state: club.state,
    PbFields.division: club.division,
    PbFields.district: club.district,
    PbFields.cnpj: club.cnpj,
    PbFields.address: club.address,
    PbFields.presidentName: club.presidentName,
    PbFields.presidentWhatsapp: club.presidentWhatsApp,
    PbFields.secretaryName: club.secretaryName,
    PbFields.secretaryWhatsapp: club.secretaryWhatsApp,
    PbFields.slug: club.slug,
    PbFields.founderInvite: founderInviteRecordId,
  };

  /// Sem `id`: o servidor gera.
  static Map<String, dynamic> term(Term term) => {
    PbFields.club: term.clubId,
    PbFields.lionsYear: term.year.startYear,
    PbFields.role: term.role.apiValue,
    PbFields.member: term.memberId,
  };

  static Map<String, dynamic> activityType(ActivityType type) => {
    ...ActivityTypeModel.createBody(
      clubId: type.clubId,
      name: type.name,
      defaultPoints: type.defaultPoints,
      description: type.description,
    ),
    PbFields.id: type.id,
  };

  /// Sem `claimed_*` nem `revoked_at`: a regra recusa.
  static Map<String, dynamic> partnerInvite(ClubInvite invite, {required String createdBy}) => {
    PbFields.id: invite.recordId,
    PbFields.kind: invite.kind.apiValue,
    PbFields.role: _required(invite.role, 'role').apiValue,
    PbFields.club: _required(invite.clubId, 'clubId'),
    PbFields.clubName: invite.clubName ?? '',
    PbFields.expiresAt: PbDate.instant(_required(invite.expiresAt, 'expiresAt')),
    PbFields.createdBy: createdBy,
  };

  static T _required<T>(T? value, String name) {
    if (value == null) throw ArgumentError.notNull(name);
    return value;
  }
}
