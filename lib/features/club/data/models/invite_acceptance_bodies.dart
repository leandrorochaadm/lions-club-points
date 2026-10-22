import 'package:lions_club_points/core/data/pb_date.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

/// Corpos de cada sub-pedido do batch do aceite. Só traduz o plano do domain;
/// não decide nada.
///
/// Plano malformado (campo obrigatório nulo) lança [ArgumentError].
abstract final class InviteAcceptanceBodies {
  /// Reivindicação. A regra do servidor recusa qualquer outro campo; o cargo
  /// só vai no convite de fundador ([withRole]).
  static Map<String, dynamic> claim(ClubInvite claimed, {required bool withRole}) => {
    PbFields.claimedBy: _required(claimed.claimedBy, 'claimedBy'),
    PbFields.claimedAt: PbDate.instant(_required(claimed.claimedAt, 'claimedAt')),
    if (withRole) PbFields.role: _required(claimed.role, 'role').apiValue,
  };

  static Map<String, dynamic> contact(ClubInvite claimed) => {
    PbFields.id: claimed.recordId,
    PbFields.invite: claimed.recordId,
    PbFields.firstName: _required(claimed.firstName, 'firstName'),
    PbFields.lastName: _required(claimed.lastName, 'lastName'),
    PbFields.whatsapp: _required(claimed.whatsApp, 'whatsApp'),
  };

  /// Sem `member`: o associado só pode nascer depois do acesso.
  static Map<String, dynamic> access(ClubAccess access, {required String inviteRecordId}) => {
    PbFields.id: access.id,
    PbFields.club: access.clubId,
    PbFields.role: access.role.apiValue,
    PbFields.user: access.authUserId,
    PbFields.invite: inviteRecordId,
    PbFields.createdBy: access.authUserId,
  };

  static Map<String, dynamic> member(Member member) => {
    ...MemberModel.createBody(clubId: member.clubId, firstName: member.firstName, lastName: member.lastName),
    PbFields.id: member.id,
  };

  static Map<String, dynamic> accessMember(String memberId) => {PbFields.member: memberId};

  /// Só o par nome/WhatsApp do cargo; os demais campos do [club] são ignorados.
  static Map<String, dynamic> clubOfficer(Club club, ClubRole role) => switch (role) {
    ClubRole.president => {
      PbFields.presidentName: club.presidentName,
      PbFields.presidentWhatsapp: club.presidentWhatsApp,
    },
    ClubRole.secretary => {
      PbFields.secretaryName: club.secretaryName,
      PbFields.secretaryWhatsapp: club.secretaryWhatsApp,
    },
  };

  static T _required<T>(T? value, String name) {
    if (value == null) throw ArgumentError.notNull(name);
    return value;
  }
}
