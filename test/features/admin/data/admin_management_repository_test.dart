import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:lions_club_points/features/admin/data/datasources/legacy_admin_remote_data_source.dart';
import 'package:lions_club_points/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements AdminRemoteDataSource {}

class _MockLegacy extends Mock implements LegacyAdminRemoteDataSource {}

final _at = DateTime.utc(2026, 10, 21, 12);

ClubInvite _invite() => ClubInvite(code: 'LIONS-AB23CD', kind: InviteKind.founder, createdAt: _at);

void main() {
  setUpAll(() {
    registerFallbackValue(_invite());
    registerFallbackValue(const Term(clubId: 'c', year: LionsYear(2026), role: ClubRole.president, memberId: 'm'));
    registerFallbackValue(ClubRole.president);
    registerFallbackValue(DateTime.utc(2026));
  });

  late _MockRemote remote;
  late AdminRepositoryImpl repository;

  setUp(() {
    remote = _MockRemote();
    repository = AdminRepositoryImpl(remote, _MockLegacy());
  });

  test('accessSlot converte o id do convite em código', () async {
    when(
      () => remote.accessSlot(clubId: 'c1', role: ClubRole.president),
    ).thenAnswer((_) async => (id: 'ac1', inviteRecordId: 'ab23cd'));

    final slot = (await repository.accessSlot(clubId: 'c1', role: ClubRole.president)).valueOrNull;

    expect(slot, (accessId: 'ac1', inviteCode: 'LIONS-AB23CD'));
  });

  test('accessSlot sem acesso devolve sucesso nulo', () async {
    when(() => remote.accessSlot(clubId: 'c1', role: ClubRole.president)).thenAnswer((_) async => null);

    final result = await repository.accessSlot(clubId: 'c1', role: ClubRole.president);

    expect(result.isSuccess, isTrue);
    expect(result.valueOrNull, isNull);
  });

  test('claimedInviteCodes converte ids em códigos', () async {
    when(
      () => remote.claimedInviteRecordIds(clubId: 'c1', role: ClubRole.president),
    ).thenAnswer((_) async => ['ab23cd']);

    expect((await repository.claimedInviteCodes(clubId: 'c1', role: ClubRole.president)).valueOrNull, ['LIONS-AB23CD']);
  });

  test('removeAccess converte códigos em ids', () async {
    when(
      () => remote.removeAccess(
        accessId: any(named: 'accessId'),
        inviteRecordId: any(named: 'inviteRecordId'),
        alsoRevokeRecordIds: any(named: 'alsoRevokeRecordIds'),
        at: any(named: 'at'),
      ),
    ).thenAnswer((_) async {});

    await repository.removeAccess(
      (accessId: 'ac1', inviteCode: 'LIONS-AB23CD'),
      at: _at,
      alsoRevoke: ['LIONS-CD45EF'],
    );

    verify(
      () => remote.removeAccess(accessId: 'ac1', inviteRecordId: 'ab23cd', alsoRevokeRecordIds: ['cd45ef'], at: _at),
    ).called(1);
  });

  test('removeAccess com 404 vira NotFound do cargo', () async {
    when(
      () => remote.removeAccess(
        accessId: any(named: 'accessId'),
        inviteRecordId: any(named: 'inviteRecordId'),
        alsoRevokeRecordIds: any(named: 'alsoRevokeRecordIds'),
        at: any(named: 'at'),
      ),
    ).thenThrow(const NotFoundException());

    final failure = (await repository.removeAccess((accessId: 'ac1', inviteCode: null), at: _at)).failureOrNull;

    expect(failure, isA<NotFound>());
    expect((failure! as NotFound).message, contains('ninguém ocupando esse cargo'));
  });

  test('savePartnerInvite converte os pendentes em ids', () async {
    when(
      () => remote.savePartnerInvite(any(), revokeRecordIds: any(named: 'revokeRecordIds')),
    ).thenAnswer((_) async {});

    await repository.savePartnerInvite(
      _invite(),
      revoke: [PartnerInvite(code: 'LIONS-CD45EF', role: ClubRole.secretary, expiresAt: _at)],
    );

    verify(() => remote.savePartnerInvite(any(), revokeRecordIds: ['cd45ef'])).called(1);
  });

  test('id repetido vira Duplicate do código; outro campo vira inesperado', () async {
    when(
      () => remote.createFounderInvite(any()),
    ).thenThrow(const DuplicateException(field: 'id'));
    expect((await repository.createFounderInvite(_invite())).failureOrNull, isA<Duplicate>());
    expect(
      ((await repository.createFounderInvite(_invite())).failureOrNull! as Duplicate).field,
      InviteCode.takenField,
    );

    when(() => remote.createFounderInvite(any())).thenThrow(const DuplicateException(field: 'x'));
    expect((await repository.createFounderInvite(_invite())).failureOrNull, isA<UnexpectedFailure>());
  });

  test('revokeInvites converte códigos em ids e cita "o convite" no 404', () async {
    when(() => remote.revokeInvites(any(), any())).thenThrow(const NotFoundException());

    final failure = (await repository.revokeInvites(['LIONS-AB23CD'], at: _at)).failureOrNull;

    verify(() => remote.revokeInvites(['ab23cd'], _at)).called(1);
    expect((failure! as NotFound).message, contains('o convite'));
  });

  test('rede fora vira NetworkFailure', () async {
    when(() => remote.upsertTerm(any())).thenThrow(const NetworkException());

    expect(
      (await repository.upsertTerm(
        const Term(clubId: 'c', year: LionsYear(2026), role: ClubRole.president, memberId: 'm'),
      )).failureOrNull,
      isA<NetworkFailure>(),
    );
  });
}
