import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity_type.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

/// Registration plan with 2 activity types (the real one has 11).
ClubRegistrationPlan registrationPlan({ClubInvite? partner}) => ClubRegistrationPlan(
  club: const Club(
    id: 'club1',
    name: 'Lions Clube',
    city: 'Ji-Paraná',
    state: 'RO',
    division: 'A',
    district: 'LC-9',
    cnpj: '12345678000190',
    address: 'Rua A, 1',
    presidentName: 'Carlos Souza',
    presidentWhatsApp: '(69) 99999-0002',
    secretaryName: '',
    secretaryWhatsApp: '',
    slug: 'lions-clube-7k2m',
  ),
  founderInvite: ClubInvite(
    code: 'LIONS-AB23CD',
    kind: InviteKind.founder,
    role: ClubRole.president,
    firstName: 'Carlos',
    lastName: 'Souza',
    whatsApp: '(69) 99999-0002',
    claimedAt: DateTime.utc(2026, 10, 20),
    claimedBy: 'u1',
    createdAt: DateTime.utc(2026, 10, 1),
  ),
  founder: const Member(id: 'mem1', clubId: 'club1', firstName: 'Carlos', lastName: 'Souza'),
  access: const ClubAccess(
    id: 'acc1',
    clubId: 'club1',
    role: ClubRole.president,
    memberId: 'mem1',
    memberName: 'Carlos Souza',
    authUserId: 'u1',
  ),
  term: const Term(clubId: 'club1', year: LionsYear(2026), role: ClubRole.president, memberId: 'mem1'),
  defaultTypes: const [
    ActivityType(id: 'ty1', clubId: 'club1', name: 'Reunião', defaultPoints: 10, description: 'Presença'),
    ActivityType(id: 'ty2', clubId: 'club1', name: 'Ação', defaultPoints: 20),
  ],
  partnerInvite:
      partner ??
      ClubInvite(
        code: 'LIONS-XY45ZW',
        kind: InviteKind.partner,
        role: ClubRole.secretary,
        clubId: 'club1',
        clubName: 'Lions Clube',
        expiresAt: DateTime.utc(2026, 10, 28, 12),
        createdAt: DateTime.utc(2026, 10, 21, 12),
      ),
);
