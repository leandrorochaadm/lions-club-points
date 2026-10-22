import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/default_activity_types.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration.dart';
import 'package:lions_club_points/features/club/domain/entities/club_registration_plan.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/founder_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';
import 'package:lions_club_points/features/club/domain/slug_generator.dart';
import 'package:lions_club_points/features/club/domain/usecases/register_club.dart';
import 'package:mocktail/mocktail.dart';

import 'invite_fakes.dart';

class _RecordingInvites extends FakeInviteRepository {
  final List<ClubRegistrationPlan> plans = [];
  List<Result<ClubRegistration>?> results = [];
  Result<ClubInvite>? contact;

  @override
  Future<Result<ClubInvite>> withContact(ClubInvite invite) async {
    calls.add('withContact');
    return contact ?? Result.success(invite);
  }

  @override
  Future<Result<ClubRegistration>> registerClub(ClubRegistrationPlan plan) async {
    calls.add('registerClub');
    plans.add(plan);
    final index = plans.length - 1;
    final result = results.isEmpty ? null : results[index < results.length ? index : results.length - 1];
    return result ??
        Result.success(
          ClubRegistration(
            club: plan.club,
            partnerInvite: PartnerInvite(
              code: plan.partnerInvite.code,
              role: plan.partnerInvite.role!,
              expiresAt: plan.partnerInvite.expiresAt,
            ),
          ),
        );
  }
}

void main() {
  late _RecordingInvites invites;
  late MockClubRepository legacy;
  late String? userId;
  var ids = 0;

  final now = DateTime.utc(2026, 10, 21, 12);

  RegisterClub build() => RegisterClub(
    legacy,
    SlugGenerator(random: Random(1)),
    invites: invites,
    currentUserId: () => userId,
    now: () => now,
    random: Random(1),
    newId: () => 'id${++ids}',
  );

  const draft = ClubDraft(
    name: 'Lions Clube Ji-Paraná',
    city: 'Ji-Paraná',
    state: 'ro',
    division: 'A',
    district: 'LC-9',
    cnpj: '12.345.678/0001-90',
    address: 'Rua A, 1',
  );

  ClubInvite founder({ClubRole? role = ClubRole.president, String? lastName = 'Souza', String? clubId}) => ClubInvite(
    code: 'LIONS-AB23CD',
    kind: InviteKind.founder,
    role: role,
    clubId: clubId,
    firstName: 'Carlos',
    lastName: lastName,
    whatsApp: '(69) 99999-0002',
    claimedAt: DateTime.utc(2026, 10, 20),
    claimedBy: 'u1',
    createdAt: DateTime.utc(2026, 10, 1),
  );

  setUpAll(() => registerFallbackValue(draft));

  setUp(() {
    invites = _RecordingInvites()..claimedInvites = Result.success([founder()]);
    legacy = MockClubRepository();
    userId = 'u1';
    ids = 0;
  });

  group('plan', () {
    test('president: club, access, term and partner invite as secretary', () async {
      final result = await build()(draft);

      expect(result.isSuccess, isTrue);
      final plan = invites.plans.single;
      expect(plan.club.state, 'RO');
      expect(plan.club.cnpj, '12345678000190');
      expect(plan.club.presidentName, 'Carlos Souza');
      expect(plan.club.presidentWhatsApp, '(69) 99999-0002');
      expect(plan.club.secretaryName, isEmpty);
      expect(plan.access.authUserId, 'u1');
      expect(plan.access.role, ClubRole.president);
      expect(plan.access.clubId, plan.club.id);
      expect(plan.access.memberId, plan.founder.id);
      expect(plan.founder.clubId, plan.club.id);
      expect(plan.term.role, ClubRole.president);
      expect(plan.term.memberId, plan.founder.id);
      expect(plan.partnerInvite.kind, InviteKind.partner);
      expect(plan.partnerInvite.role, ClubRole.secretary);
      expect(plan.partnerInvite.clubId, plan.club.id);
      expect(plan.partnerInvite.createdAt, now);
      expect(plan.partnerInvite.expiresAt, now.add(InviteCode.partnerValidity));
      expect(plan.founderInvite.code, 'LIONS-AB23CD');
      expect(result.valueOrNull!.partnerInvite.code, plan.partnerInvite.code);
    });

    test('secretary fills the secretary fields and invites a president', () async {
      invites.claimedInvites = Result.success([founder(role: ClubRole.secretary)]);

      await build()(draft);

      final plan = invites.plans.single;
      expect(plan.club.secretaryName, 'Carlos Souza');
      expect(plan.club.presidentName, isEmpty);
      expect(plan.partnerInvite.role, ClubRole.president);
    });

    test('has the default activity types, all in the new club', () async {
      await build()(draft);

      final types = invites.plans.single.defaultTypes;
      expect(types, hasLength(DefaultActivityTypes.all.length));
      expect(types.map((t) => t.clubId).toSet(), {invites.plans.single.club.id});
      expect(types.map((t) => t.id).toSet(), hasLength(types.length));
    });
  });

  group('refusals', () {
    test('invalid state never reaches the repository', () async {
      final result = await build()(draft.copyWith(state: 'XX'));

      expect(result.failureOrNull, isA<ValidationFailure>());
      expect(invites.calls, isEmpty);
    });

    test('no session', () async {
      userId = null;

      expect((await build()(draft)).failureOrNull, isA<PermissionDenied>());
      expect(invites.calls, isEmpty);
    });

    test('account that already has a club', () async {
      invites.access = const Result.success(true);

      expect((await build()(draft)).failureOrNull, isA<AccountHasClub>());
      expect(invites.calls, isNot(contains('registerClub')));
    });

    test('hasAccess failure is passed along', () async {
      invites.access = const Result.failure(networkFailure);

      expect((await build()(draft)).failureOrNull, isA<NetworkFailure>());
    });

    test('myClaimedInvites failure is passed along', () async {
      invites.claimedInvites = const Result.failure(networkFailure);

      expect((await build()(draft)).failureOrNull, isA<NetworkFailure>());
    });

    test('no pending founder invite', () async {
      invites.claimedInvites = Result.success([founder(clubId: 'c1')]);

      expect((await build()(draft)).failureOrNull, isA<InvalidInvite>());
      expect(invites.calls, isNot(contains('registerClub')));
    });

    test('founder invite without a role', () async {
      invites.claimedInvites = Result.success([founder(role: null)]);

      expect((await build()(draft)).failureOrNull, isA<InvalidInvite>());
    });

    test('missing contact', () async {
      invites.contact = Result.success(founder(lastName: null));

      expect((await build()(draft)).failureOrNull, isA<InvalidInvite>());
    });

    test('blank last name', () async {
      invites.contact = Result.success(founder(lastName: '  '));

      expect((await build()(draft)).failureOrNull, isA<InvalidInvite>());
    });

    test('withContact failure is passed along', () async {
      invites.contact = const Result.failure(networkFailure);

      expect((await build()(draft)).failureOrNull, isA<NetworkFailure>());
    });
  });

  group('server answers', () {
    test('taken invite code once: rebuilds the plan and succeeds', () async {
      invites.results = [const Result.failure(Duplicate('x', field: InviteCode.takenField)), null];

      final result = await build()(draft);
      final repo = invites;

      expect(result.isSuccess, isTrue);
      expect(repo.plans, hasLength(2));
      expect(repo.plans[0].club.id, isNot(repo.plans[1].club.id));
    });

    test('taken invite code always: gives up after the max attempts', () async {
      invites.results = [const Result.failure(Duplicate('x', field: InviteCode.takenField))];

      final result = await build()(draft);

      expect(result.failureOrNull, isA<Failure>());
      expect(invites.plans, hasLength(InviteCode.maxGenerationAttempts));
    });

    test('cnpj duplicate is passed along without retrying', () async {
      invites.results = [const Result.failure(Duplicate('x', field: ClubDraftFields.cnpj))];

      final result = await build()(draft);

      expect((result.failureOrNull as Duplicate).field, ClubDraftFields.cnpj);
      expect(invites.plans, hasLength(1));
    });

    test('InvalidInvite is passed along', () async {
      invites.results = [const Result.failure(InvalidInvite())];

      expect((await build()(draft)).failureOrNull, isA<InvalidInvite>());
    });
  });

  test('without invites, uses the legacy path', () async {
    when(
      () => legacy.register(
        draft: any(named: 'draft'),
        slug: any(named: 'slug'),
      ),
    ).thenAnswer((_) async => const Result.failure(NetworkFailure()));

    final result = await RegisterClub(legacy, SlugGenerator(random: Random(1)))(draft);

    expect(result.failureOrNull, isA<NetworkFailure>());
    verify(
      () => legacy.register(
        draft: any(named: 'draft'),
        slug: any(named: 'slug'),
      ),
    ).called(1);
  });

  test('ClubRole.opposite', () {
    expect(ClubRole.president.opposite, ClubRole.secretary);
    expect(ClubRole.secretary.opposite, ClubRole.president);
  });

  group('FounderInvite.pendingOf', () {
    test('picks the first pending founder invite', () {
      expect(FounderInvite.pendingOf([founder()])?.code, 'LIONS-AB23CD');
    });

    test('ignores revoked, used and partner invites', () {
      final list = [
        founder().copyWith(revokedAt: DateTime.utc(2026, 10, 21)),
        founder(clubId: 'c1'),
        founder().copyWith(kind: InviteKind.partner),
      ];

      expect(FounderInvite.pendingOf(list), isNull);
      expect(FounderInvite.from(list).pending, isFalse);
    });
  });
}
