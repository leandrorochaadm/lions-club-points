import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/admin/data/datasources/admin_remote_data_source.dart';
import 'package:lions_club_points/features/admin/data/datasources/legacy_admin_remote_data_source.dart';
import 'package:lions_club_points/features/admin/data/repositories/admin_repository_impl.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pocketbase/pocketbase.dart';

import '../../../helpers/fake_pocketbase.dart';
import '../../../helpers/fake_session.dart';

class _MockLegacy extends Mock implements LegacyAdminRemoteDataSource {}

void main() {
  setUpAll(() => registerFallbackValue(ClubRole.president));

  late FakePocketBase fake;
  late _MockLegacy legacy;
  late AdminRepositoryImpl repository;

  void setUpWith(FakePbHandler handler) {
    fake = FakePocketBase(onRequest: handler);
    legacy = _MockLegacy();
    repository = AdminRepositoryImpl(AdminRemoteDataSource(() => fake.client), legacy);
  }

  test('sessão de usuário comum recebe PermissionDenied', () async {
    setUpWith((_) => FakePocketBase.json(FakePocketBase.listPage(const [])));
    fake.client.authStore.save(fakeJwt(), RecordModel.fromJson(userRecord()));

    final result = await repository.listClubs();

    expect(result, isA<Failed<Object?>>());
    expect(result.failureOrNull, isA<PermissionDenied>());
  });

  test('clube inexistente cita "o clube"', () async {
    setUpWith((_) => FakePocketBase.json(FakePocketBase.errorBody(404), status: 404));
    fake.client.authStore.save(fakeJwt(), RecordModel.fromJson(superuserRecord()));

    final failure = (await repository.clubDetail('c1')).failureOrNull;

    expect(failure, isA<NotFound>());
    expect((failure! as NotFound).message, contains('o clube'));
  });

  test('revokeAccess vai para o legado e não toca o PocketBase', () async {
    setUpWith((_) => FakePocketBase.json(FakePocketBase.listPage(const [])));
    when(
      () => legacy.revokeAccess(
        clubId: any(named: 'clubId'),
        role: any(named: 'role'),
      ),
    ).thenAnswer((_) async {});

    final result = await repository.revokeAccess(clubId: 'c1', role: ClubRole.president);

    expect(result.isSuccess, isTrue);
    verify(() => legacy.revokeAccess(clubId: 'c1', role: ClubRole.president)).called(1);
    expect(fake.calls, isEmpty);
  });
}
