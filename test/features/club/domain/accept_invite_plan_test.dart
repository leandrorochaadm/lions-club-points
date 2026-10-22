import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/usecases/accept_invite.dart';

import 'invite_fakes.dart';

void main() {
  late FakeInviteRepository invites;
  late int signUps;
  String? userId;
  var ids = 0;

  AcceptInvite build() => AcceptInvite(
    MockClubRepository(),
    ({required username, required password}) async {
      signUps++;
      userId = 'u1';
      return const Result.success(null);
    },
    invites: invites,
    currentUserId: () => userId,
    now: () => DateTime.utc(2027, 3, 10, 12),
    newId: () => 'id${++ids}',
  );

  InviteSignUp draft(InviteKind kind) => InviteSignUp(
    code: 'LIONS-AB23CD',
    fullName: 'Carlos Souza',
    whatsApp: '(69) 99999-0002',
    password: 'reuniao2026',
    confirmation: 'reuniao2026',
    kind: kind,
    role: ClubRole.secretary,
  );

  ClubInvite invite(InviteKind kind, {String? clubId, ClubRole? role}) => ClubInvite(
    code: 'LIONS-AB23CD',
    kind: kind,
    clubId: clubId,
    role: role,
    createdAt: DateTime.utc(2027),
  );

  setUp(() {
    invites = FakeInviteRepository();
    signUps = 0;
    userId = null;
    ids = 0;
  });

  test('founder: plan has only the claimed invite and needs a club', () async {
    invites.invite = Result.success(invite(InviteKind.founder));

    final result = await build()(draft(InviteKind.founder));

    expect((result as Success<AcceptedInvite>).value.needsClub, isTrue);
    expect(invites.plan!.isFounder, isTrue);
    expect(invites.plan!.claimed.claimedBy, 'u1');
    expect(invites.plan!.claimed.role, ClubRole.secretary);
    expect(invites.calls, ['inviteByCode', 'hasAccess', 'myClaimedInvites', 'claimInvite']);
  });

  test('partner: plan carries access, member, term and club, then saves the term', () async {
    invites.invite = Result.success(invite(InviteKind.partner, clubId: 'c1', role: ClubRole.secretary));

    final result = await build()(draft(InviteKind.partner));

    expect((result as Success<AcceptedInvite>).value.needsClub, isFalse);
    final plan = invites.plan!;
    expect(plan.access!.authUserId, 'u1');
    expect(plan.access!.memberId, plan.member!.id);
    expect(plan.term!.memberId, plan.member!.id);
    expect(plan.clubOfficerUpdate!.id, 'c1');
    expect(invites.term, plan.term);
  });

  test('term failure is ignored', () async {
    invites.invite = Result.success(invite(InviteKind.partner, clubId: 'c1', role: ClubRole.secretary));
    invites.termResult = const Result.failure(networkFailure);

    expect(await build()(draft(InviteKind.partner)), isA<Success<AcceptedInvite>>());
  });

  test('missing invite refuses before creating the account', () async {
    final result = await build()(draft(InviteKind.partner));

    expect((result as Failed<AcceptedInvite>).failure, isA<InvalidInvite>());
    expect(signUps, 0);
  });

  test('account that already has access is refused after sign up', () async {
    invites.invite = Result.success(invite(InviteKind.founder));
    invites.access = const Result.success(true);

    final result = await build()(draft(InviteKind.founder));

    expect((result as Failed<AcceptedInvite>).failure, isA<AccountHasClub>());
    expect(invites.plan, isNull);
  });

  test('pending founder invite blocks a second acceptance', () async {
    invites.invite = Result.success(invite(InviteKind.founder));
    invites.claimedInvites = Result.success([invite(InviteKind.founder)]);

    final result = await build()(draft(InviteKind.founder));

    expect((result as Failed<AcceptedInvite>).failure, isA<AccountHasClub>());
  });

  test('claim failure is returned and the term is not saved', () async {
    invites.invite = Result.success(invite(InviteKind.partner, clubId: 'c1', role: ClubRole.secretary));
    invites.claim = const Result.failure(InvalidInvite());

    final result = await build()(draft(InviteKind.partner));

    expect((result as Failed<AcceptedInvite>).failure, isA<InvalidInvite>());
    expect(invites.term, isNull);
  });
}
