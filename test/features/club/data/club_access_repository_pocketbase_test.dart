import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/data/repositories/club_repository_impl.dart';
import 'package:lions_club_points/features/club/domain/entities/club_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/invite_kind.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/entities/term.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';
import 'package:mocktail/mocktail.dart';

class _MockSource extends Mock implements ClubRemoteDataSource {}

final _at = DateTime.utc(2026, 10, 21, 12);

ClubInvite _invite() => ClubInvite(
  code: 'LIONS-ABCD2345',
  kind: InviteKind.partner,
  role: ClubRole.secretary,
  clubId: 'c1',
  createdAt: _at,
);

void main() {
  late _MockSource source;
  late ClubAccessRepositoryImpl repo;

  setUpAll(() {
    registerFallbackValue(_invite());
    registerFallbackValue(const Term(clubId: 'c', year: LionsYear(2026), role: ClubRole.president, memberId: 'm'));
    registerFallbackValue(DateTime.utc(2026));
  });

  setUp(() {
    source = _MockSource();
    repo = ClubAccessRepositoryImpl(source);
  });

  test('pendingPartnerInvites maps models to entities', () async {
    when(() => source.pendingPartnerInvites('c1')).thenAnswer(
      (_) async => [PartnerInviteModel(code: 'LIONS-AB23CD', role: 'secretary', expiresAt: _at)],
    );

    final result = await repo.pendingPartnerInvites('c1');

    expect(result.valueOrNull!.single.role, ClubRole.secretary);
    expect(result.valueOrNull!.single.code, 'LIONS-AB23CD');
  });

  group('savePartnerInvite', () {
    test('converts codes to record ids', () async {
      when(
        () => source.savePartnerInvite(
          any(),
          createdBy: any(named: 'createdBy'),
          revokeRecordIds: any(named: 'revokeRecordIds'),
        ),
      ).thenAnswer((_) async {});

      final result = await repo.savePartnerInvite(
        _invite(),
        createdBy: 'u1',
        revoke: const [PartnerInvite(code: 'LIONS-AB23CD', role: ClubRole.secretary)],
      );

      expect(result.isSuccess, isTrue);
      verify(
        () =>
            source.savePartnerInvite(any(), createdBy: 'u1', revokeRecordIds: [InviteCode.toRecordId('LIONS-AB23CD')]),
      ).called(1);
    });

    test('duplicate id is the taken-code failure', () async {
      when(
        () => source.savePartnerInvite(
          any(),
          createdBy: any(named: 'createdBy'),
          revokeRecordIds: any(named: 'revokeRecordIds'),
        ),
      ).thenThrow(const DuplicateException(field: 'id'));

      final failure = (await repo.savePartnerInvite(_invite(), createdBy: 'u1')).failureOrNull;

      expect(failure, isA<Duplicate>().having((f) => f.field, 'field', InviteCode.takenField));
    });

    test('duplicate on another field is unexpected', () async {
      when(
        () => source.savePartnerInvite(
          any(),
          createdBy: any(named: 'createdBy'),
          revokeRecordIds: any(named: 'revokeRecordIds'),
        ),
      ).thenThrow(const DuplicateException(field: 'cnpj'));

      expect((await repo.savePartnerInvite(_invite(), createdBy: 'u1')).failureOrNull, isA<UnexpectedFailure>());
    });

    test('not found names the pending invite', () async {
      when(
        () => source.savePartnerInvite(
          any(),
          createdBy: any(named: 'createdBy'),
          revokeRecordIds: any(named: 'revokeRecordIds'),
        ),
      ).thenThrow(const NotFoundException());

      final failure = (await repo.savePartnerInvite(_invite(), createdBy: 'u1')).failureOrNull;

      expect(failure, isA<NotFound>().having((f) => f.what, 'what', 'o convite pendente'));
    });
  });

  test('revokeInvites sends record ids and the instant', () async {
    when(() => source.revokeInvites(any(), any())).thenAnswer((_) async {});

    final result = await repo.revokeInvites(const [
      PartnerInvite(code: 'LIONS-AB23CD', role: ClubRole.secretary),
    ], at: _at);

    expect(result.isSuccess, isTrue);
    verify(() => source.revokeInvites([InviteCode.toRecordId('LIONS-AB23CD')], _at)).called(1);
  });

  test('upsertTerm delegates to the source', () async {
    when(() => source.upsertTerm(any())).thenAnswer((_) async {});

    final result = await repo.upsertTerm(
      const Term(clubId: 'c1', year: LionsYear(2026), role: ClubRole.president, memberId: 'm1'),
    );

    expect(result.isSuccess, isTrue);
  });

  test('loginOf returns the login and maps not found', () async {
    when(() => source.loginOf('u2')).thenAnswer((_) async => '699');
    expect((await repo.loginOf('u2')).valueOrNull, '699');

    when(() => source.loginOf('u3')).thenThrow(const NotFoundException());
    expect((await repo.loginOf('u3')).failureOrNull, isA<NotFound>());
  });

  test('resetPassword succeeds and maps permission denied', () async {
    when(() => source.resetPassword(userId: 'u2', login: '699')).thenAnswer((_) async {});
    expect((await repo.resetPassword(userId: 'u2', login: '699')).isSuccess, isTrue);

    when(() => source.resetPassword(userId: 'u3', login: '699')).thenThrow(const PermissionDeniedException());
    expect((await repo.resetPassword(userId: 'u3', login: '699')).failureOrNull, isA<PermissionDenied>());
  });
}
