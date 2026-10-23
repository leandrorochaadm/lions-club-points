import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/club/data/models/club_access_model.dart';
import 'package:lions_club_points/features/club/data/models/term_model.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';
import 'package:lions_club_points/features/ranking/data/datasources/ranking_remote_data_source.dart';
import 'package:lions_club_points/features/ranking/data/repositories/ranking_repository_impl.dart';
import 'package:lions_club_points/features/ranking/domain/repositories/ranking_repository.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements RankingRemoteDataSource {}

void main() {
  late _MockRemote remote;
  late RankingRepositoryImpl repository;

  setUp(() {
    remote = _MockRemote();
    repository = RankingRepositoryImpl(remote);
  });

  test('is a RankingSourceRepository', () {
    expect(repository, isA<RankingSourceRepository>());
  });

  test('members returns entities', () async {
    when(() => remote.members('c1')).thenAnswer(
      (_) async => [const MemberModel(id: 'm1', clubId: 'c1', firstName: 'Ana', lastName: 'Costa', active: true)],
    );
    final result = await repository.members('c1');

    expect(result.valueOrNull!.single.id, 'm1');
  });

  test('accesses returns entities', () async {
    when(() => remote.accesses('c1')).thenAnswer(
      (_) async => [
        const ClubAccessModel(
          id: 'a1',
          clubId: 'c1',
          role: 'president',
          memberId: 'm1',
          memberName: 'Ana Costa',
          authUserId: 'u1',
        ),
      ],
    );
    final result = await repository.accesses('c1');

    expect(result.valueOrNull!.single.role, ClubRole.president);
  });

  test('terms asks the datasource for the start year', () async {
    when(() => remote.terms('c1', 2026)).thenAnswer(
      (_) async => [const TermModel(clubId: 'c1', lionsYear: 2026, role: 'president', memberId: 'm1')],
    );
    final result = await repository.terms('c1', const LionsYear(2026));

    expect(result.valueOrNull!.single.memberId, 'm1');
    verify(() => remote.terms('c1', 2026)).called(1);
  });

  test('member not found becomes NotFound with the label', () async {
    when(() => remote.member('x')).thenThrow(const NotFoundException());
    final failure = (await repository.member('x')).failureOrNull;

    expect(failure, isA<NotFound>());
    expect(failure!.message, contains('este associado'));
  });

  test('network exception becomes NetworkFailure', () async {
    when(() => remote.member('x')).thenThrow(const NetworkException());

    expect((await repository.member('x')).failureOrNull, isA<NetworkFailure>());
  });
}
