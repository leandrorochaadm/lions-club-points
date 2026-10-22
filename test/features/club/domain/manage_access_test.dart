import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/usecases/manage_access.dart';
import 'package:mocktail/mocktail.dart';

class _MockLegacy extends Mock implements ClubAccessRepository {}

class _MockManagement extends Mock implements AccessManagementRepository {}

final _now = DateTime.utc(2026, 10, 21, 12);

const _club = Club(
  id: 'c1',
  name: 'Lions X',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LC-9',
  cnpj: '12345678000190',
  address: 'Rua A, 1',
  presidentName: '',
  presidentWhatsApp: '',
  secretaryName: '',
  secretaryWhatsApp: '',
  slug: 'lions-x',
);

const _me = ClubAccess(
  id: 'ac1',
  clubId: 'c1',
  role: ClubRole.president,
  memberId: 'm1',
  memberName: 'Ana',
  authUserId: 'u1',
);
const _mate = ClubAccess(
  id: 'ac2',
  clubId: 'c1',
  role: ClubRole.secretary,
  memberId: 'm2',
  memberName: 'Beto',
  authUserId: 'u2',
);

PartnerInvite _pending(String code) => PartnerInvite(code: code, role: ClubRole.secretary, expiresAt: _now);

void main() {
  late _MockLegacy legacy;
  late _MockManagement management;
  String? userId;

  setUpAll(() {
    registerFallbackValue(
      ClubInvite(
        code: 'X',
        kind: InviteKind.partner,
        role: ClubRole.secretary,
        clubId: 'c1',
        clubName: 'x',
        createdAt: DateTime.utc(2026),
      ),
    );
    registerFallbackValue(const Term(clubId: 'c1', year: LionsYear(2026), role: ClubRole.president, memberId: 'm'));
    registerFallbackValue(<PartnerInvite>[]);
    registerFallbackValue(DateTime.utc(2026));
  });

  setUp(() {
    legacy = _MockLegacy();
    management = _MockManagement();
    userId = 'u1';
    when(() => legacy.list('c1')).thenAnswer((_) async => const Result.success([_me]));
    when(() => management.pendingPartnerInvites('c1')).thenAnswer((_) async => Result.success([_pending('OLD')]));
    when(
      () => management.savePartnerInvite(
        any(),
        createdBy: any(named: 'createdBy'),
        revoke: any(named: 'revoke'),
      ),
    ).thenAnswer((_) async => const Result.success(null));
    when(
      () => management.revokeInvites(any(), at: any(named: 'at')),
    ).thenAnswer((_) async => const Result.success(null));
    when(() => management.upsertTerm(any())).thenAnswer((_) async => const Result.success(null));
    when(() => management.loginOf('u2')).thenAnswer((_) async => const Result.success('69999990002'));
    when(
      () => management.resetPassword(
        userId: any(named: 'userId'),
        login: any(named: 'login'),
      ),
    ).thenAnswer((_) async => const Result.success(null));
  });

  ManageAccess build({bool withManagement = true}) => ManageAccess(
    legacy,
    () => _now,
    Random(1),
    management: withManagement ? management : null,
    currentUserId: withManagement ? () => userId : null,
  );

  group('legacy path (no management)', () {
    test('delegates without reading session', () async {
      when(() => legacy.issuePartnerInvite()).thenAnswer((_) async => Result.success(_pending('A')));
      when(() => legacy.revokePartnerInvite()).thenAnswer((_) async => const Result.success(null));
      when(() => legacy.resetAccess(ClubRole.secretary)).thenAnswer((_) async => const Result.success('l'));
      final useCase = build(withManagement: false);

      expect((await useCase.issuePartnerInvite(_club)).isSuccess, isTrue);
      expect((await useCase.revokePartnerInvite(_club)).isSuccess, isTrue);
      expect((await useCase.resetAccess(_club, ClubRole.secretary)).valueOrNull, 'l');
      verifyNever(() => legacy.list(any()));
    });

    test('transfer only calls the legacy repository', () async {
      when(
        () => legacy.transfer(accessId: 'ac1', memberId: 'm9', authUserId: 'u1'),
      ).thenAnswer((_) async => const Result.success(null));

      final result = await build(withManagement: false).transfer(access: _me, memberId: 'm9');

      expect(result.isSuccess, isTrue);
      verifyZeroInteractions(management);
    });
  });

  group('issuePartnerInvite', () {
    test('issues the opposite role, revoking pending ones', () async {
      final result = await build().issuePartnerInvite(_club);

      final invite = result.valueOrNull!;
      expect(invite.role, ClubRole.secretary);
      expect(invite.expiresAt, _now.add(InviteCode.partnerValidity));
      final captured = verify(
        () => management.savePartnerInvite(
          captureAny(),
          createdBy: 'u1',
          revoke: captureAny(named: 'revoke'),
        ),
      ).captured;
      expect((captured[0] as ClubInvite).code, invite.code);
      expect((captured[0] as ClubInvite).clubName, 'Lions X');
      expect((captured[1] as List<PartnerInvite>).single.code, 'OLD');
    });

    test('no session is PermissionDenied', () async {
      userId = null;

      final result = await build().issuePartnerInvite(_club);

      expect(result.failureOrNull, isA<PermissionDenied>());
      verifyNever(
        () => management.savePartnerInvite(
          any(),
          createdBy: any(named: 'createdBy'),
          revoke: any(named: 'revoke'),
        ),
      );
    });

    test('caller without access is PermissionDenied', () async {
      userId = 'u9';

      expect((await build().issuePartnerInvite(_club)).failureOrNull, isA<PermissionDenied>());
    });

    test('opposite role taken is PermissionDenied', () async {
      when(() => legacy.list('c1')).thenAnswer((_) async => const Result.success([_me, _mate]));

      expect((await build().issuePartnerInvite(_club)).failureOrNull, isA<PermissionDenied>());
    });

    test('list failure is returned', () async {
      when(() => legacy.list('c1')).thenAnswer((_) async => const Result.failure(NetworkFailure()));

      expect((await build().issuePartnerInvite(_club)).failureOrNull, isA<NetworkFailure>());
    });

    test('pending read failure is returned', () async {
      when(
        () => management.pendingPartnerInvites('c1'),
      ).thenAnswer((_) async => const Result.failure(NetworkFailure()));

      expect((await build().issuePartnerInvite(_club)).failureOrNull, isA<NetworkFailure>());
    });

    test('repeated code retries and then succeeds', () async {
      var calls = 0;
      when(
        () => management.savePartnerInvite(
          any(),
          createdBy: any(named: 'createdBy'),
          revoke: any(named: 'revoke'),
        ),
      ).thenAnswer((_) async {
        calls++;
        return calls == 1
            ? const Result.failure(Duplicate('x', field: InviteCode.takenField))
            : const Result.success(null);
      });

      final result = await build().issuePartnerInvite(_club);

      expect(result.isSuccess, isTrue);
      expect(calls, 2);
    });

    test('always repeated code gives up as UnexpectedFailure', () async {
      when(
        () => management.savePartnerInvite(
          any(),
          createdBy: any(named: 'createdBy'),
          revoke: any(named: 'revoke'),
        ),
      ).thenAnswer((_) async => const Result.failure(Duplicate('x', field: InviteCode.takenField)));

      final result = await build().issuePartnerInvite(_club);

      expect(result.failureOrNull, isA<UnexpectedFailure>());
      verify(
        () => management.savePartnerInvite(
          any(),
          createdBy: any(named: 'createdBy'),
          revoke: any(named: 'revoke'),
        ),
      ).called(InviteCode.maxGenerationAttempts);
    });

    test('other save failure is returned without retry', () async {
      when(
        () => management.savePartnerInvite(
          any(),
          createdBy: any(named: 'createdBy'),
          revoke: any(named: 'revoke'),
        ),
      ).thenAnswer((_) async => const Result.failure(NetworkFailure()));

      expect((await build().issuePartnerInvite(_club)).failureOrNull, isA<NetworkFailure>());
      verify(
        () => management.savePartnerInvite(
          any(),
          createdBy: any(named: 'createdBy'),
          revoke: any(named: 'revoke'),
        ),
      ).called(1);
    });
  });

  group('revokePartnerInvite', () {
    test('revokes pending invites at now', () async {
      final result = await build().revokePartnerInvite(_club);

      expect(result.isSuccess, isTrue);
      verify(() => management.revokeInvites(any(that: hasLength(1)), at: _now)).called(1);
    });

    test('nothing pending writes nothing', () async {
      when(() => management.pendingPartnerInvites('c1')).thenAnswer((_) async => const Result.success([]));

      expect((await build().revokePartnerInvite(_club)).isSuccess, isTrue);
      verifyNever(() => management.revokeInvites(any(), at: any(named: 'at')));
    });

    test('no session is PermissionDenied', () async {
      userId = '';

      expect((await build().revokePartnerInvite(_club)).failureOrNull, isA<PermissionDenied>());
    });

    test('pending read failure is returned', () async {
      when(
        () => management.pendingPartnerInvites('c1'),
      ).thenAnswer((_) async => const Result.failure(NetworkFailure()));

      expect((await build().revokePartnerInvite(_club)).failureOrNull, isA<NetworkFailure>());
    });
  });

  group('resetAccess', () {
    setUp(() {
      when(() => legacy.list('c1')).thenAnswer((_) async => const Result.success([_me, _mate]));
    });

    test('resets the mate password to the login and returns it', () async {
      final result = await build().resetAccess(_club, ClubRole.secretary);

      expect(result.valueOrNull, '69999990002');
      verify(() => management.resetPassword(userId: 'u2', login: '69999990002')).called(1);
    });

    test('empty role is NotFound', () async {
      when(() => legacy.list('c1')).thenAnswer((_) async => const Result.success([_me]));

      expect((await build().resetAccess(_club, ClubRole.secretary)).failureOrNull, isA<NotFound>());
    });

    test('own access is PermissionDenied', () async {
      final result = await build().resetAccess(_club, ClubRole.president);

      expect(result.failureOrNull, isA<PermissionDenied>());
      verifyNever(
        () => management.resetPassword(
          userId: any(named: 'userId'),
          login: any(named: 'login'),
        ),
      );
    });

    test('loginOf failure is returned', () async {
      when(() => management.loginOf('u2')).thenAnswer((_) async => const Result.failure(NotFound('x')));

      expect((await build().resetAccess(_club, ClubRole.secretary)).failureOrNull, isA<NotFound>());
    });

    test('resetPassword failure is returned', () async {
      when(
        () => management.resetPassword(
          userId: any(named: 'userId'),
          login: any(named: 'login'),
        ),
      ).thenAnswer((_) async => const Result.failure(PermissionDenied()));

      expect((await build().resetAccess(_club, ClubRole.secretary)).failureOrNull, isA<PermissionDenied>());
    });

    test('no session is PermissionDenied', () async {
      userId = null;

      expect((await build().resetAccess(_club, ClubRole.secretary)).failureOrNull, isA<PermissionDenied>());
    });
  });

  group('transfer', () {
    setUp(() {
      when(
        () => legacy.transfer(accessId: 'ac2', memberId: 'm9', authUserId: 'u2'),
      ).thenAnswer((_) async => const Result.success(null));
    });

    test('moves the access, then upserts the term of the current year', () async {
      final result = await build().transfer(access: _mate, memberId: 'm9');

      expect(result.isSuccess, isTrue);
      final term = verify(() => management.upsertTerm(captureAny())).captured.single as Term;
      expect(term.clubId, 'c1');
      expect(term.role, ClubRole.secretary);
      expect(term.memberId, 'm9');
      expect(term.year, LionsYear.fromDate(_now));
    });

    test('transfer failure skips the term', () async {
      when(
        () => legacy.transfer(accessId: 'ac2', memberId: 'm9', authUserId: 'u2'),
      ).thenAnswer((_) async => const Result.failure(PermissionDenied()));

      final result = await build().transfer(access: _mate, memberId: 'm9');

      expect(result.failureOrNull, isA<PermissionDenied>());
      verifyNever(() => management.upsertTerm(any()));
    });

    test('term failure fails the transfer', () async {
      when(() => management.upsertTerm(any())).thenAnswer((_) async => const Result.failure(NetworkFailure()));

      expect((await build().transfer(access: _mate, memberId: 'm9')).failureOrNull, isA<NetworkFailure>());
    });
  });
}
