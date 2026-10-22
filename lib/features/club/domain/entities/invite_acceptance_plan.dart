import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

part 'invite_acceptance_plan.freezed.dart';

/// Tudo o que o aceite de um convite grava, pronto para o repository enviar.
///
/// Fundador: só [claimed] (com `role` escolhido, `claimedAt` e `claimedBy`).
/// Parceiro: [access], [member], [term] e [clubOfficerUpdate] também. O vínculo
/// `club_access.invite` sai de `claimed.recordId`. A ordem do batch é do
/// repository. Nenhuma validação aqui: quem valida é o usecase.
@freezed
abstract class InviteAcceptancePlan with _$InviteAcceptancePlan {
  @Assert(
    '(access == null) == (member == null) && (member == null) == (term == null) && (term == null) == (clubOfficerUpdate == null)',
    'parceiro leva acesso, associado, mandato e clube; fundador, nenhum',
  )
  const factory InviteAcceptancePlan({
    required ClubInvite claimed,
    ClubAccess? access,
    Member? member,
    Term? term,
    Club? clubOfficerUpdate,
  }) = _InviteAcceptancePlan;

  const InviteAcceptancePlan._();

  bool get isFounder => access == null;
}
