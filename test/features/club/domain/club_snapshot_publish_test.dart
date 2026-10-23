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
import 'package:lions_club_points/features/club/domain/entities/invite_sign_up.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/club/domain/public_snapshot_publisher.dart';
import 'package:lions_club_points/features/club/domain/repositories/club_repository.dart';
import 'package:lions_club_points/features/club/domain/usecases/accept_invite.dart';
import 'package:lions_club_points/features/club/domain/usecases/close_year.dart';
import 'package:lions_club_points/features/club/domain/usecases/manage_access.dart';
import 'package:mocktail/mocktail.dart';

import 'invite_fakes.dart';

class _MockAccessRepo extends Mock implements ClubAccessRepository {}

class _MockManagement extends Mock implements AccessManagementRepository {}

class _Publisher implements PublicSnapshotPublisher {
  final calls = <(String, LionsYear)>[];
  bool fail = false;
  bool throws = false;

  @override
  Future<Result<void>> call(Club club, LionsYear year) async {
    calls.add((club.id, year));
    if (throws) throw StateError('boom');
    return fail ? const Result.failure(NetworkFailure()) : const Result.success(null);
  }
}

const _club = Club(
  id: 'c1',
  name: 'Lions X',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: '',
  presidentWhatsApp: '',
  secretaryName: '',
  secretaryWhatsApp: '',
  slug: 'lions-x',
);
const _mate = ClubAccess(
  id: 'ac2',
  clubId: 'c1',
  role: ClubRole.secretary,
  memberId: 'm2',
  memberName: 'Beto',
  authUserId: 'u2',
);
const _year = LionsYear(2026);
final _moment = DateTime(2026, 10, 21, 9);

void main() {
  late _Publisher publisher;
  late MockClubRepository clubs;

  setUpAll(() {
    registerFallbackValue(_year);
    registerFallbackValue(const Term(clubId: 'c1', year: _year, role: ClubRole.president, memberId: 'm'));
  });

  setUp(() {
    publisher = _Publisher();
    clubs = MockClubRepository();
  });

  group('CloseYear', () {
    void stub({Result<YearStatus>? status, Result<void>? close}) {
      when(
        () => clubs.yearStatus('c1', _year),
      ).thenAnswer((_) async => status ?? Result.success(YearStatus.open(_year)));
      when(() => clubs.closeYear('c1', _year)).thenAnswer((_) async => close ?? const Result.success(null));
    }

    CloseYear build() => CloseYear(clubs, publisher: publisher);

    test('close year should publish the closed year', () async {
      stub();

      final result = await build()('c1', _year, club: _club);

      expect(result.isSuccess, isTrue);
      expect(publisher.calls, [('c1', _year)]);
    });

    test('close year should not publish on failure', () async {
      stub(close: const Result.failure(NetworkFailure()));
      expect(await build()('c1', _year, club: _club), isA<Failed<void>>());

      stub(status: const Result.failure(NetworkFailure()));
      expect(await build()('c1', _year, club: _club), isA<Failed<void>>());

      stub(status: Result.success(YearStatus.open(_year).copyWith(closedAt: DateTime(2026, 8))));
      expect(await build()('c1', _year, club: _club), isA<Failed<void>>());

      expect(publisher.calls, isEmpty);
    });

    test('close year should not publish without matching club', () async {
      stub();

      expect((await build()('c1', _year)).isSuccess, isTrue);
      expect((await build()('c1', _year, club: _club.copyWith(id: 'c2'))).isSuccess, isTrue);

      expect(publisher.calls, isEmpty);
    });
  });

  group('AcceptInvite', () {
    late FakeInviteRepository invites;
    String? userId;

    AcceptInvite build({bool legacy = false}) => AcceptInvite(
      clubs,
      ({required username, required password}) async {
        userId = 'u1';
        return const Result.success(null);
      },
      invites: legacy ? null : invites,
      currentUserId: legacy ? null : () => userId,
      now: legacy ? null : () => _moment,
      newId: legacy ? null : () => 'id1',
      publisher: publisher,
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

    ClubInvite invite(InviteKind kind) => ClubInvite(
      code: 'LIONS-AB23CD',
      kind: kind,
      clubId: kind == InviteKind.partner ? 'c1' : null,
      role: kind == InviteKind.partner ? ClubRole.secretary : null,
      createdAt: DateTime.utc(2026),
    );

    setUp(() {
      invites = FakeInviteRepository();
      userId = null;
      when(() => clubs.currentClub()).thenAnswer((_) async => const Result.success(_club));
    });

    test('accept partner should publish current year', () async {
      invites.invite = Result.success(invite(InviteKind.partner));

      final result = await build()(draft(InviteKind.partner));

      expect(result.isSuccess, isTrue);
      expect(publisher.calls, [('c1', _year)]);
    });

    test('accept partner should publish even when term fails', () async {
      invites.invite = Result.success(invite(InviteKind.partner));
      invites.termResult = const Result.failure(NetworkFailure());

      expect((await build()(draft(InviteKind.partner))).isSuccess, isTrue);
      expect(publisher.calls, [('c1', _year)]);
    });

    test('accept founder should not publish', () async {
      invites.invite = Result.success(invite(InviteKind.founder));

      expect((await build()(draft(InviteKind.founder))).isSuccess, isTrue);

      expect(publisher.calls, isEmpty);
      verifyNever(() => clubs.currentClub());
    });

    test('accept should not publish on failure or legacy', () async {
      invites.invite = Result.success(invite(InviteKind.partner));
      invites.claim = const Result.failure(NetworkFailure());
      expect(await build()(draft(InviteKind.partner)), isA<Failed<AcceptedInvite>>());

      invites.invite = const Result.success(null);
      expect(await build()(draft(InviteKind.partner)), isA<Failed<AcceptedInvite>>());

      expect(publisher.calls, isEmpty);
      verifyNever(() => clubs.currentClub());
    });

    test('accept should keep success when club read fails', () async {
      invites.invite = Result.success(invite(InviteKind.partner));
      when(() => clubs.currentClub()).thenAnswer((_) async => const Result.failure(NoClubForAccount()));
      expect((await build()(draft(InviteKind.partner))).isSuccess, isTrue);

      when(() => clubs.currentClub()).thenAnswer((_) async => Result.success(_club.copyWith(id: 'c2')));
      expect((await build()(draft(InviteKind.partner))).isSuccess, isTrue);

      expect(publisher.calls, isEmpty);
    });

    test('accept should keep success when publish fails', () async {
      invites.invite = Result.success(invite(InviteKind.partner));
      publisher.fail = true;
      expect((await build()(draft(InviteKind.partner))).isSuccess, isTrue);

      publisher.throws = true;
      expect((await build()(draft(InviteKind.partner))).isSuccess, isTrue);
    });
  });

  group('ManageAccess', () {
    late _MockAccessRepo legacy;
    late _MockManagement management;

    ManageAccess build({bool withManagement = true, bool withClubs = true}) => ManageAccess(
      legacy,
      () => _moment,
      Random(1),
      management: withManagement ? management : null,
      currentUserId: withManagement ? () => 'u1' : null,
      clubs: withClubs ? clubs : null,
      publisher: publisher,
    );

    setUp(() {
      legacy = _MockAccessRepo();
      management = _MockManagement();
      when(
        () => legacy.transfer(accessId: 'ac2', memberId: 'm9', authUserId: 'u2'),
      ).thenAnswer((_) async => const Result.success(null));
      when(() => management.upsertTerm(any())).thenAnswer((_) async => const Result.success(null));
      when(() => clubs.currentClub()).thenAnswer((_) async => const Result.success(_club));
    });

    test('transfer should publish current lions year', () async {
      expect((await build().transfer(access: _mate, memberId: 'm9')).isSuccess, isTrue);
      expect(publisher.calls, [('c1', _year)]);

      publisher.calls.clear();
      final july = ManageAccess(
        legacy,
        () => DateTime(2027, 6, 30),
        Random(1),
        management: management,
        currentUserId: () => 'u1',
        clubs: clubs,
        publisher: publisher,
      );
      await july.transfer(access: _mate, memberId: 'm9');
      expect(publisher.calls, [('c1', _year)]);
    });

    test('transfer should not publish on failure, without clubs or legacy', () async {
      when(
        () => legacy.transfer(accessId: 'ac2', memberId: 'm9', authUserId: 'u2'),
      ).thenAnswer((_) async => const Result.failure(PermissionDenied()));
      expect(await build().transfer(access: _mate, memberId: 'm9'), isA<Failed<void>>());

      when(
        () => legacy.transfer(accessId: 'ac2', memberId: 'm9', authUserId: 'u2'),
      ).thenAnswer((_) async => const Result.success(null));
      when(() => management.upsertTerm(any())).thenAnswer((_) async => const Result.failure(NetworkFailure()));
      expect(await build().transfer(access: _mate, memberId: 'm9'), isA<Failed<void>>());

      when(() => management.upsertTerm(any())).thenAnswer((_) async => const Result.success(null));
      expect((await build(withClubs: false).transfer(access: _mate, memberId: 'm9')).isSuccess, isTrue);
      expect((await build(withManagement: false).transfer(access: _mate, memberId: 'm9')).isSuccess, isTrue);

      expect(publisher.calls, isEmpty);
    });

    test('invite and reset should never publish', () async {
      when(() => legacy.list('c1')).thenAnswer((_) async => const Result.success([_mate]));
      when(() => management.pendingPartnerInvites('c1')).thenAnswer((_) async => const Result.success([]));

      await build().revokePartnerInvite(_club);
      await build().resetAccess(_club, ClubRole.president);

      expect(publisher.calls, isEmpty);
      verifyNever(() => clubs.currentClub());
    });
  });
}
