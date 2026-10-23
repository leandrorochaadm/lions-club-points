import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

part 'club_registration_plan.freezed.dart';

/// Tudo o que o cadastro do clube grava, pronto para o repository enviar num
/// batch sem decidir nada.
///
/// O vínculo `club_access.invite` sai de `founderInvite.recordId`; por isso
/// [ClubAccess] não ganha campo novo. A ordem do batch é do repository.
/// Nenhuma validação aqui: quem valida é o usecase que monta o plano.
@freezed
abstract class ClubRegistrationPlan with _$ClubRegistrationPlan {
  const factory ClubRegistrationPlan({
    required Club club,
    required ClubInvite founderInvite,
    required Member founder,
    required ClubAccess access,
    required Term term,
    required List<ActivityType> defaultTypes,
    required ClubInvite partnerInvite,
  }) = _ClubRegistrationPlan;
}
