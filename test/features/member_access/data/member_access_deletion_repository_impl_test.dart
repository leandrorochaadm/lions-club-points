import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/member_access/data/datasources/member_access_remote_data_source.dart';
import 'package:lions_club_points/features/member_access/data/repositories/member_access_deletion_repository_impl.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access_deletion_outcome.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements MemberAccessRemoteDataSource {}

void main() {
  group('MemberAccessDeletionRepositoryImpl', () {
    late _MockDataSource remote;
    late MemberAccessDeletionRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = MemberAccessDeletionRepositoryImpl(remote);
    });

    // REQ-033: João deletes his access: the data source is asked once
    test('should return the deletion outcome of the data source', () async {
      when(() => remote.deleteMine()).thenAnswer((_) async => MemberAccessDeletionOutcome.deleted);

      final result = await repository.deleteMine();

      expect(result.valueOrNull, MemberAccessDeletionOutcome.deleted);
      verify(() => remote.deleteMine()).called(1);
    });

    // REQ-033: a refusal or an unexpected error becomes a failure
    test('should return a failure when the data source throws', () async {
      when(() => remote.deleteMine()).thenAnswer((_) async => throw const PermissionDeniedException());
      expect((await repository.deleteMine()).failureOrNull, isA<PermissionDenied>());

      when(() => remote.deleteMine()).thenAnswer((_) async => throw const UnexpectedException());
      expect((await repository.deleteMine()).failureOrNull, isA<UnexpectedFailure>());
    });
  });
}
