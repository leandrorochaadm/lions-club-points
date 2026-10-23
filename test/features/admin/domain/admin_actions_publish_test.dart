import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/domain/repositories/admin_repository.dart';
import 'package:lions_club_points/features/admin/domain/usecases/admin_actions.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:mocktail/mocktail.dart';

import '../admin_fakes.dart';

class _MockRepository extends Mock implements AdminRepository {}

class _MockManagement extends Mock implements AdminManagementRepository {}

class _Publisher implements PublicSnapshotPublisher {
  final calls = <(String, LionsYear)>[];

  @override
  Future<Result<void>> call(Club club, LionsYear year) async {
    calls.add((club.id, year));
    return const Result.success(null);
  }
}

const _ok = Result<void>.success(null);
const _slot = (accessId: 'ac1', inviteCode: 'LIONS-AB23CD');
final _now = DateTime(2026, 10, 21, 9);

void main() {
  late _MockRepository repository;
  late _MockManagement management;
  late _Publisher publisher;

  AdminActions build({bool legacy = false}) => AdminActions(
    repository,
    () => _now,
    Random(1),
    management: legacy ? null : management,
    publisher: publisher,
  );

  Future<Result<void>> restore({bool legacy = false}) =>
      build(legacy: legacy).restoreAccess(clubId: 'c1', role: ClubRole.president, memberId: 'm3', authUserId: 'u9');

  Future<Result<void>> revoke() => build().revokeAccess(clubId: 'c1', role: ClubRole.president);

  setUpAll(() {
    registerFallbackValue(ClubRole.president);
    registerFallbackValue(const Term(clubId: 'c', year: LionsYear(2026), role: ClubRole.president, memberId: 'm'));
    registerFallbackValue(<String>[]);
    registerFallbackValue(<PartnerInvite>[]);
    registerFallbackValue(_slot);
    registerFallbackValue(ClubInvite(code: 'LIONS-AAAAAA', kind: InviteKind.partner, createdAt: DateTime.utc(2026)));
    registerFallbackValue(DateTime.utc(2026));
  });

  setUp(() {
    repository = _MockRepository();
    management = _MockManagement();
    publisher = _Publisher();
    when(
      () => management.saveAccess(
        clubId: any(named: 'clubId'),
        role: any(named: 'role'),
        memberId: any(named: 'memberId'),
        authUserId: any(named: 'authUserId'),
      ),
    ).thenAnswer((_) async => _ok);
    when(() => management.upsertTerm(any())).thenAnswer((_) async => _ok);
    when(
      () => management.pendingPartnerInvites('c1'),
    ).thenAnswer((_) async => const Result<List<PartnerInvite>>.success([]));
    when(
      () => management.accessSlot(
        clubId: any(named: 'clubId'),
        role: any(named: 'role'),
      ),
    ).thenAnswer((_) async => const Result<AdminAccessSlot?>.success(_slot));
    when(
      () => management.claimedInviteCodes(
        clubId: any(named: 'clubId'),
        role: any(named: 'role'),
      ),
    ).thenAnswer((_) async => const Result<List<String>>.success([]));
    when(
      () => management.removeAccess(
        any(),
        at: any(named: 'at'),
        alsoRevoke: any(named: 'alsoRevoke'),
      ),
    ).thenAnswer((_) async => _ok);
    when(() => repository.clubDetail('c1')).thenAnswer(
      (_) async => Result<AdminClubDetail>.success(detalhePadrao().copyWith(club: clubCompleto.copyWith(id: 'c1'))),
    );
    when(
      () => repository.restoreAccess(
        clubId: any(named: 'clubId'),
        role: any(named: 'role'),
        memberId: any(named: 'memberId'),
        authUserId: any(named: 'authUserId'),
      ),
    ).thenAnswer((_) async => _ok);
  });

  test('restore should publish current year', () async {
    expect((await restore()).isSuccess, isTrue);
    expect(publisher.calls, [('c1', const LionsYear(2026))]);
  });

  test('revoke should publish current year', () async {
    expect((await revoke()).isSuccess, isTrue);
    expect(publisher.calls, [('c1', const LionsYear(2026))]);
  });

  test('admin should not publish on failure, club read failure or legacy', () async {
    when(
      () => management.accessSlot(
        clubId: any(named: 'clubId'),
        role: any(named: 'role'),
      ),
    ).thenAnswer((_) async => const Result<AdminAccessSlot?>.success(null));
    expect(await revoke(), isA<Failed<void>>());

    when(
      () => management.saveAccess(
        clubId: any(named: 'clubId'),
        role: any(named: 'role'),
        memberId: any(named: 'memberId'),
        authUserId: any(named: 'authUserId'),
      ),
    ).thenAnswer((_) async => const Result<void>.failure(NetworkFailure()));
    expect(await restore(), isA<Failed<void>>());
    expect(publisher.calls, isEmpty);

    when(
      () => repository.clubDetail('c1'),
    ).thenAnswer((_) async => const Result<AdminClubDetail>.failure(NetworkFailure()));
    when(
      () => management.accessSlot(
        clubId: any(named: 'clubId'),
        role: any(named: 'role'),
      ),
    ).thenAnswer((_) async => const Result<AdminAccessSlot?>.success(_slot));
    expect((await revoke()).isSuccess, isTrue);
    expect(publisher.calls, isEmpty);

    expect((await restore(legacy: true)).isSuccess, isTrue);
    expect(publisher.calls, isEmpty);
  });

  test('admin invites should never publish', () async {
    when(() => management.savePartnerInvite(any(), revoke: any(named: 'revoke'))).thenAnswer((_) async => _ok);
    when(() => management.createFounderInvite(any())).thenAnswer((_) async => _ok);
    when(
      () => management.accessSlot(
        clubId: any(named: 'clubId'),
        role: any(named: 'role'),
      ),
    ).thenAnswer((_) async => const Result<AdminAccessSlot?>.success(null));

    await build().issuePartnerInvite(
      club: clubCompleto.copyWith(id: 'c1'),
      role: ClubRole.secretary,
    );
    await build().issueFounderInvite(note: 'x');

    expect(publisher.calls, isEmpty);
    verifyNever(() => repository.clubDetail(any()));
  });
}
