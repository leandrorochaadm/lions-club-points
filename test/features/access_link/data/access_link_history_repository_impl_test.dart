import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_history_repository_impl.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_removal_outcome.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements AccessLinkRemoteDataSource {}

void main() {
  group('AccessLinkHistoryRepositoryImpl', () {
    late _MockDataSource remote;
    late AccessLinkHistoryRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = AccessLinkHistoryRepositoryImpl(remote);
    });

    // REQ-050: the board lists João's links: the data source is asked once
    test('should return the links of the data source', () async {
      const entries = <AccessLinkHistoryEntry>[];
      when(() => remote.history('m-joao')).thenAnswer((_) async => entries);

      final result = await repository.ofMember('m-joao');

      expect(result.valueOrNull, same(entries));
      verify(() => remote.history('m-joao')).called(1);
    });

    // REQ-050: the board removes the access of João's link: the data source is asked once
    test('should return the removal outcome of the data source', () async {
      when(() => remote.removeAccess('l-used')).thenAnswer((_) async => AccessRemovalOutcome.removed);

      expect(await repository.removeAccess('l-used'), const Success(AccessRemovalOutcome.removed));
      verify(() => remote.removeAccess('l-used')).called(1);
    });

    // REQ-050: a refusal, no internet or a server error become a failure
    test('should return a failure when the data source throws', () async {
      when(() => remote.history('m-joao')).thenAnswer((_) async => throw const PermissionDeniedException());
      when(() => remote.removeAccess('l-used')).thenAnswer((_) async => throw const UnexpectedException());

      expect((await repository.ofMember('m-joao')).failureOrNull, isA<PermissionDenied>());
      expect(await repository.removeAccess('l-used'), const Failed<AccessRemovalOutcome>(UnexpectedFailure()));

      when(() => remote.removeAccess('l-used')).thenAnswer((_) async => throw const NetworkException());
      expect(await repository.removeAccess('l-used'), const Failed<AccessRemovalOutcome>(NetworkFailure()));
    });
  });
}
