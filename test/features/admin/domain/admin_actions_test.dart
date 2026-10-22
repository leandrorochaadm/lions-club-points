import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/domain/repositories/admin_repository.dart';
import 'package:lions_club_points/features/admin/domain/usecases/admin_actions.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';
import 'package:mocktail/mocktail.dart';

import '../admin_fakes.dart';

class _MockRepository extends Mock implements AdminRepository {}

class _MockManagement extends Mock implements AdminManagementRepository {}

final _now = DateTime.utc(2026, 10, 21, 12);
final _club = clubCompleto.copyWith(id: 'c1', name: 'Lions X');
const _ok = Result<void>.success(null);
const _slot = (accessId: 'ac1', inviteCode: 'LIONS-AB23CD');
const _duplicate = Result<void>.failure(Duplicate('x', field: InviteCode.takenField));

PartnerInvite _pending(String code, ClubRole role, {DateTime? expiresAt}) =>
    PartnerInvite(code: code, role: role, expiresAt: expiresAt ?? DateTime.utc(2026, 11));

ClubInvite _invite({
  InviteKind kind = InviteKind.founder,
  DateTime? claimedAt,
  DateTime? revokedAt,
  DateTime? expiresAt,
}) => ClubInvite(
  code: 'LIONS-AB23CD',
  kind: kind,
  expiresAt: expiresAt ?? DateTime.utc(2026, 12),
  claimedAt: claimedAt,
  revokedAt: revokedAt,
  createdAt: DateTime.utc(2026, 10),
);

void main() {
  setUpAll(() {
    registerFallbackValue(ClubRole.president);
    registerFallbackValue(
      ClubInvite(code: 'LIONS-AAAAAA', kind: InviteKind.partner, createdAt: DateTime.utc(2026)),
    );
    registerFallbackValue(
      const Term(clubId: 'c', year: LionsYear(2026), role: ClubRole.president, memberId: 'm'),
    );
    registerFallbackValue(_slot);
    registerFallbackValue(<PartnerInvite>[]);
    registerFallbackValue(DateTime.utc(2026));
  });

  late _MockRepository legacy;
  late _MockManagement management;
  late AdminActions actions;

  AdminActions build({DateTime? now}) => AdminActions(legacy, () => now ?? _now, Random(1), management: management);

  setUp(() {
    legacy = _MockRepository();
    management = _MockManagement();
    actions = build();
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
      () => management.pendingPartnerInvites(any()),
    ).thenAnswer((_) async => const Result<List<PartnerInvite>>.success([]));
    when(() => management.revokeInvites(any(), at: any(named: 'at'))).thenAnswer((_) async => _ok);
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
    ).thenAnswer((_) async => const Result<List<String>>.success(['LIONS-AB23CD']));
    when(
      () => management.removeAccess(
        any(),
        at: any(named: 'at'),
        alsoRevoke: any(named: 'alsoRevoke'),
      ),
    ).thenAnswer((_) async => _ok);
    when(() => management.savePartnerInvite(any(), revoke: any(named: 'revoke'))).thenAnswer((_) async => _ok);
    when(() => management.createFounderInvite(any())).thenAnswer((_) async => _ok);
  });

  Future<Result<void>> restore() =>
      actions.restoreAccess(clubId: 'c1', role: ClubRole.president, memberId: 'm3', authUserId: 'u9');

  group('restoreAccess', () {
    test('sem pendente grava acesso e mandato e não revoga nada', () async {
      expect((await restore()).isSuccess, isTrue);

      verify(
        () => management.saveAccess(clubId: 'c1', role: ClubRole.president, memberId: 'm3', authUserId: 'u9'),
      ).called(1);
      final term = verify(() => management.upsertTerm(captureAny())).captured.single as Term;
      expect(term.year, const LionsYear(2026));
      expect(term.role, ClubRole.president);
      expect(term.memberId, 'm3');
      verifyNever(() => management.revokeInvites(any(), at: any(named: 'at')));
    });

    test('revoga só o pendente do mesmo cargo', () async {
      when(() => management.pendingPartnerInvites('c1')).thenAnswer(
        (_) async => Result<List<PartnerInvite>>.success([
          _pending('LIONS-AAAAAA', ClubRole.president),
          _pending('LIONS-BBBBBB', ClubRole.secretary),
        ]),
      );

      await restore();

      verify(() => management.revokeInvites(['LIONS-AAAAAA'], at: _now)).called(1);
    });

    test('o ano leonístico vira em 1º de julho', () async {
      await build(now: DateTime(2027, 6, 30)).restoreAccess(
        clubId: 'c1',
        role: ClubRole.president,
        memberId: 'm3',
        authUserId: 'u9',
      );

      final term = verify(() => management.upsertTerm(captureAny())).captured.single as Term;
      expect(term.year, const LionsYear(2026));
    });

    test('falha no acesso encerra antes do mandato', () async {
      when(
        () => management.saveAccess(
          clubId: any(named: 'clubId'),
          role: any(named: 'role'),
          memberId: any(named: 'memberId'),
          authUserId: any(named: 'authUserId'),
        ),
      ).thenAnswer((_) async => const Result<void>.failure(NetworkFailure()));

      expect((await restore()).failureOrNull, isA<NetworkFailure>());
      verifyNever(() => management.upsertTerm(any()));
    });

    test('falha no mandato encerra antes da leitura dos pendentes', () async {
      when(() => management.upsertTerm(any())).thenAnswer((_) async => const Result<void>.failure(NetworkFailure()));

      expect((await restore()).failureOrNull, isA<NetworkFailure>());
      verifyNever(() => management.pendingPartnerInvites(any()));
    });

    test('falha ao revogar é repassada', () async {
      when(
        () => management.pendingPartnerInvites('c1'),
      ).thenAnswer((_) async => Result<List<PartnerInvite>>.success([_pending('LIONS-AAAAAA', ClubRole.president)]));
      when(
        () => management.revokeInvites(any(), at: any(named: 'at')),
      ).thenAnswer((_) async => const Result<void>.failure(NotFound()));

      expect((await restore()).failureOrNull, isA<NotFound>());
    });
  });

  group('revokeAccess', () {
    Future<Result<void>> revoke() => actions.revokeAccess(clubId: 'c1', role: ClubRole.president);

    test('revoga o acesso e o convite dele, sem tocar o mandato', () async {
      expect((await revoke()).isSuccess, isTrue);

      verify(() => management.removeAccess(_slot, at: _now, alsoRevoke: <String>[])).called(1);
      verifyNever(() => management.upsertTerm(any()));
    });

    test('outro convite reivindicado do cargo também é revogado', () async {
      when(
        () => management.accessSlot(clubId: 'c1', role: ClubRole.president),
      ).thenAnswer((_) async => const Result<AdminAccessSlot?>.success((accessId: 'ac1', inviteCode: null)));
      when(
        () => management.claimedInviteCodes(clubId: 'c1', role: ClubRole.president),
      ).thenAnswer((_) async => const Result<List<String>>.success(['LIONS-CD45EF']));

      await revoke();

      verify(
        () => management.removeAccess(
          (accessId: 'ac1', inviteCode: null),
          at: _now,
          alsoRevoke: ['LIONS-CD45EF'],
        ),
      ).called(1);
    });

    test('falha ao ler os convites reivindicados não escreve', () async {
      when(
        () => management.claimedInviteCodes(
          clubId: any(named: 'clubId'),
          role: any(named: 'role'),
        ),
      ).thenAnswer((_) async => const Result<List<String>>.failure(NetworkFailure()));

      expect((await revoke()).failureOrNull, isA<NetworkFailure>());
      verifyNever(
        () => management.removeAccess(
          any(),
          at: any(named: 'at'),
          alsoRevoke: any(named: 'alsoRevoke'),
        ),
      );
    });

    test('cargo vago é NotFound e não escreve', () async {
      when(
        () => management.accessSlot(
          clubId: any(named: 'clubId'),
          role: any(named: 'role'),
        ),
      ).thenAnswer((_) async => const Result<AdminAccessSlot?>.success(null));

      final failure = (await revoke()).failureOrNull;

      expect(failure, isA<NotFound>());
      expect(failure!.message, 'Não encontramos ninguém ocupando esse cargo.');
      verifyNever(
        () => management.removeAccess(
          any(),
          at: any(named: 'at'),
          alsoRevoke: any(named: 'alsoRevoke'),
        ),
      );
    });

    test('falha ao ler o acesso é repassada', () async {
      when(
        () => management.accessSlot(
          clubId: any(named: 'clubId'),
          role: any(named: 'role'),
        ),
      ).thenAnswer((_) async => const Result<AdminAccessSlot?>.failure(PermissionDenied()));

      expect((await revoke()).failureOrNull, isA<PermissionDenied>());
    });
  });

  group('issuePartnerInvite', () {
    Future<Result<PartnerInvite>> issue() => actions.issuePartnerInvite(club: _club, role: ClubRole.secretary);

    setUp(() {
      when(
        () => management.accessSlot(
          clubId: any(named: 'clubId'),
          role: any(named: 'role'),
        ),
      ).thenAnswer((_) async => const Result<AdminAccessSlot?>.success(null));
    });

    test('cargo vago, sem pendente: cria o convite de 7 dias', () async {
      final result = await issue();

      final saved = verify(
        () => management.savePartnerInvite(captureAny(), revoke: captureAny(named: 'revoke')),
      ).captured;
      final invite = saved[0] as ClubInvite;
      expect(invite.kind, InviteKind.partner);
      expect(invite.role, ClubRole.secretary);
      expect(invite.clubId, 'c1');
      expect(invite.clubName, 'Lions X');
      expect(invite.expiresAt, DateTime.utc(2026, 10, 28, 12));
      expect(invite.createdAt, _now);
      expect(invite.code, matches(RegExp('^LIONS-[A-Z2-9]{6}\$')));
      expect(saved[1], isEmpty);
      final partner = (result as Success<PartnerInvite>).value;
      expect(partner.code, invite.code);
      expect(partner.role, ClubRole.secretary);
      expect(partner.expiresAt, invite.expiresAt);
    });

    test('revoga todos os pendentes do clube, vencidos inclusos', () async {
      final pending = [
        _pending('LIONS-AAAAAA', ClubRole.secretary),
        _pending('LIONS-BBBBBB', ClubRole.president, expiresAt: DateTime.utc(2026, 9)),
      ];
      when(
        () => management.pendingPartnerInvites('c1'),
      ).thenAnswer((_) async => Result<List<PartnerInvite>>.success(pending));

      await issue();

      verify(() => management.savePartnerInvite(any(), revoke: pending)).called(1);
    });

    test('cargo ocupado é PermissionDenied e não escreve', () async {
      when(
        () => management.accessSlot(
          clubId: any(named: 'clubId'),
          role: any(named: 'role'),
        ),
      ).thenAnswer((_) async => const Result<AdminAccessSlot?>.success(_slot));

      expect((await issue()).failureOrNull, isA<PermissionDenied>());
      verifyNever(() => management.pendingPartnerInvites(any()));
      verifyNever(() => management.savePartnerInvite(any(), revoke: any(named: 'revoke')));
    });

    test('código repetido uma vez sorteia outro e mantém os pendentes', () async {
      final pending = [_pending('LIONS-AAAAAA', ClubRole.secretary)];
      when(
        () => management.pendingPartnerInvites('c1'),
      ).thenAnswer((_) async => Result<List<PartnerInvite>>.success(pending));
      var calls = 0;
      when(() => management.savePartnerInvite(any(), revoke: any(named: 'revoke'))).thenAnswer(
        (_) async => ++calls == 1 ? _duplicate : _ok,
      );

      final result = await issue();

      expect(result.isSuccess, isTrue);
      final captured = verify(() => management.savePartnerInvite(captureAny(), revoke: pending)).captured;
      expect(captured, hasLength(2));
      expect((captured[0] as ClubInvite).code, isNot((captured[1] as ClubInvite).code));
    });

    test('código sempre repetido esgota as tentativas', () async {
      when(() => management.savePartnerInvite(any(), revoke: any(named: 'revoke'))).thenAnswer((_) async => _duplicate);

      expect((await issue()).failureOrNull, isA<UnexpectedFailure>());
      verify(
        () => management.savePartnerInvite(any(), revoke: any(named: 'revoke')),
      ).called(InviteCode.maxGenerationAttempts);
    });

    test('outra falha é repassada sem repetir', () async {
      when(
        () => management.savePartnerInvite(any(), revoke: any(named: 'revoke')),
      ).thenAnswer((_) async => const Result<void>.failure(NotFound('o convite pendente')));

      expect((await issue()).failureOrNull, isA<NotFound>());
      verify(() => management.savePartnerInvite(any(), revoke: any(named: 'revoke'))).called(1);
    });
  });

  group('issueFounderInvite', () {
    test('a nota é aparada e o prazo é de 30 dias', () async {
      final result = await actions.issueFounderInvite(note: '  Lions Ji-Paraná  ');

      final invite = verify(() => management.createFounderInvite(captureAny())).captured.single as ClubInvite;
      expect(invite.kind, InviteKind.founder);
      expect(invite.note, 'Lions Ji-Paraná');
      expect(invite.role, isNull);
      expect(invite.clubId, isNull);
      expect(invite.clubName, isNull);
      expect(invite.expiresAt, DateTime.utc(2026, 11, 20, 12));
      final admin = (result as Success<AdminInvite>).value;
      expect(admin.code, invite.code);
      expect(admin.note, 'Lions Ji-Paraná');
      expect(admin.createdAt, _now);
      expect(admin.expiresAt, invite.expiresAt);
    });

    test('nota em branco vira nula', () async {
      final result = await actions.issueFounderInvite(note: '   ');

      final invite = verify(() => management.createFounderInvite(captureAny())).captured.single as ClubInvite;
      expect(invite.note, isNull);
      expect((result as Success<AdminInvite>).value.note, isNull);
    });

    test('código repetido uma vez sorteia outro', () async {
      var calls = 0;
      when(() => management.createFounderInvite(any())).thenAnswer((_) async => ++calls == 1 ? _duplicate : _ok);

      expect((await actions.issueFounderInvite(note: 'a')).isSuccess, isTrue);

      final codes = verify(() => management.createFounderInvite(captureAny())).captured.cast<ClubInvite>();
      expect(codes, hasLength(2));
      expect(codes[0].code, isNot(codes[1].code));
    });

    test('código sempre repetido esgota as tentativas', () async {
      when(() => management.createFounderInvite(any())).thenAnswer((_) async => _duplicate);

      expect((await actions.issueFounderInvite(note: 'a')).failureOrNull, isA<UnexpectedFailure>());
      verify(() => management.createFounderInvite(any())).called(InviteCode.maxGenerationAttempts);
    });

    test('outra falha é repassada sem repetir', () async {
      when(
        () => management.createFounderInvite(any()),
      ).thenAnswer((_) async => const Result<void>.failure(NetworkFailure()));

      expect((await actions.issueFounderInvite(note: 'a')).failureOrNull, isA<NetworkFailure>());
      verify(() => management.createFounderInvite(any())).called(1);
    });
  });

  group('revokeFounderInvite', () {
    void found(ClubInvite? invite) => when(
      () => management.inviteByCode('LIONS-AB23CD'),
    ).thenAnswer((_) async => Result<ClubInvite?>.success(invite));

    test('pendente é cancelado', () async {
      found(_invite());

      expect((await actions.revokeFounderInvite('LIONS-AB23CD')).isSuccess, isTrue);
      verify(() => management.revokeInvites(['LIONS-AB23CD'], at: _now)).called(1);
    });

    test('vencido e não reivindicado também', () async {
      found(_invite(expiresAt: DateTime.utc(2026, 9)));

      await actions.revokeFounderInvite('LIONS-AB23CD');

      verify(() => management.revokeInvites(['LIONS-AB23CD'], at: _now)).called(1);
    });

    for (final (name, invite) in <(String, ClubInvite?)>[
      ('inexistente', null),
      ('parceiro', _invite(kind: InviteKind.partner)),
      ('já reivindicado', _invite(claimedAt: DateTime.utc(2026, 10, 2))),
      ('já revogado', _invite(revokedAt: DateTime.utc(2026, 10, 2))),
    ]) {
      test('$name é InvalidInvite e não escreve', () async {
        found(invite);

        expect((await actions.revokeFounderInvite('LIONS-AB23CD')).failureOrNull, isA<InvalidInvite>());
        verifyNever(() => management.revokeInvites(any(), at: any(named: 'at')));
      });
    }

    test('falha na leitura é repassada', () async {
      when(
        () => management.inviteByCode(any()),
      ).thenAnswer((_) async => const Result<ClubInvite?>.failure(NetworkFailure()));

      expect((await actions.revokeFounderInvite('LIONS-AB23CD')).failureOrNull, isA<NetworkFailure>());
    });
  });

  test('sem management repassa ao legado, sem ler relógio nem sorteio', () async {
    final legacyActions = AdminActions(
      legacy,
      () => fail('o relógio não pode ser lido no caminho legado'),
      _FailingRandom(),
    );
    const done = Result<void>.success(null);
    when(
      () => legacy.restoreAccess(
        clubId: any(named: 'clubId'),
        role: any(named: 'role'),
        memberId: any(named: 'memberId'),
        authUserId: any(named: 'authUserId'),
      ),
    ).thenAnswer((_) async => done);
    when(
      () => legacy.revokeAccess(
        clubId: any(named: 'clubId'),
        role: any(named: 'role'),
      ),
    ).thenAnswer((_) async => done);
    when(
      () => legacy.issuePartnerInvite(
        clubId: any(named: 'clubId'),
        role: any(named: 'role'),
      ),
    ).thenAnswer((_) async => Result.success(_pending('LIONS-AAAAAA', ClubRole.secretary)));
    when(
      () => legacy.issueFounderInvite(note: any(named: 'note')),
    ).thenAnswer((_) async => const Result.success(AdminInvite(code: 'LIONS-AAAAAA')));
    when(() => legacy.revokeFounderInvite(any())).thenAnswer((_) async => done);

    await legacyActions.restoreAccess(clubId: 'c1', role: ClubRole.president, memberId: 'm3', authUserId: 'u9');
    await legacyActions.revokeAccess(clubId: 'c1', role: ClubRole.president);
    await legacyActions.issuePartnerInvite(club: _club, role: ClubRole.secretary);
    await legacyActions.issueFounderInvite(note: '  Lions  ');
    await legacyActions.revokeFounderInvite('LIONS-AB23CD');

    verify(
      () => legacy.restoreAccess(clubId: 'c1', role: ClubRole.president, memberId: 'm3', authUserId: 'u9'),
    ).called(1);
    verify(() => legacy.revokeAccess(clubId: 'c1', role: ClubRole.president)).called(1);
    verify(() => legacy.issuePartnerInvite(clubId: 'c1', role: ClubRole.secretary)).called(1);
    verify(() => legacy.issueFounderInvite(note: '  Lions  ')).called(1);
    verify(() => legacy.revokeFounderInvite('LIONS-AB23CD')).called(1);
  });
}

class _FailingRandom implements Random {
  @override
  bool nextBool() => fail('sorteio no caminho legado');

  @override
  double nextDouble() => fail('sorteio no caminho legado');

  @override
  int nextInt(int max) => fail('sorteio no caminho legado');
}
