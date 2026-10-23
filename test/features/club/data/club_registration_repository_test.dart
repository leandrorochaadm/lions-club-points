import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/data/pb_schema.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/club/data/datasources/club_remote_data_source.dart';
import 'package:lions_club_points/features/club/data/models/invite_models.dart';
import 'package:lions_club_points/features/club/data/repositories/club_repository_impl.dart';
import 'package:lions_club_points/features/club/domain/entities/club_draft.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/invite_code.dart';
import 'package:mocktail/mocktail.dart';

import 'registration_plan_fixture.dart';

class _MockSource extends Mock implements ClubRemoteDataSource {}

void main() {
  late _MockSource source;
  late ClubRepositoryImpl repo;
  final plan = registrationPlan();

  setUpAll(() => registerFallbackValue(plan));

  setUp(() {
    source = _MockSource();
    repo = ClubRepositoryImpl(source);
  });

  group('registerClub', () {
    test('success builds the registration from the plan', () async {
      when(() => source.registerClub(any())).thenAnswer((_) async {});

      final result = await repo.registerClub(plan);

      final registration = result.valueOrNull!;
      expect(registration.club, plan.club);
      expect(registration.partnerInvite.code, 'LIONS-XY45ZW');
      expect(registration.partnerInvite.role, ClubRole.secretary);
      expect(registration.partnerInvite.expiresAt, plan.partnerInvite.expiresAt);
    });

    Future<Failure?> failWith(String? field) async {
      when(() => source.registerClub(any())).thenThrow(DuplicateException(field: field));
      return (await repo.registerClub(plan)).failureOrNull;
    }

    test('duplicate cnpj', () async {
      final failure = await failWith(PbFields.cnpj);

      expect(failure, isA<Duplicate>().having((f) => f.field, 'field', ClubDraftFields.cnpj));
    });

    test('duplicate id asks for a new invite code', () async {
      final failure = await failWith(PbFields.id);

      expect(failure, isA<Duplicate>().having((f) => f.field, 'field', InviteCode.takenField));
    });

    test('duplicate founder invite is an invalid invite', () async {
      expect(await failWith(PbFields.founderInvite), isA<InvalidInvite>());
      expect(await failWith(PbFields.invite), isA<InvalidInvite>());
    });

    test('any other duplicate is generic and has no field', () async {
      final failure = await failWith(PbFields.slug);

      expect(failure, isA<Duplicate>().having((f) => f.field, 'field', isNull));
    });

    test('network error', () async {
      when(() => source.registerClub(any())).thenThrow(const NetworkException());

      expect((await repo.registerClub(plan)).failureOrNull, isA<NetworkFailure>());
    });
  });

  group('withContact', () {
    test('fills the contact on the invite', () async {
      when(() => source.inviteContact('ab23cd')).thenAnswer(
        (_) async => const InviteContactModel(firstName: 'Ana', lastName: 'Lima', whatsApp: '(69) 90000-0000'),
      );

      final invite = (await repo.withContact(plan.founderInvite)).valueOrNull!;

      expect(invite.firstName, 'Ana');
      expect(invite.whatsApp, '(69) 90000-0000');
    });

    test('no contact leaves the invite as it was', () async {
      when(() => source.inviteContact('ab23cd')).thenAnswer((_) async => null);

      expect((await repo.withContact(plan.founderInvite)).valueOrNull, plan.founderInvite);
    });
  });
}
