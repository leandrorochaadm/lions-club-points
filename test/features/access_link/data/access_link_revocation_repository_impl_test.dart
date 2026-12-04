import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/data/repositories/access_link_revocation_repository_impl.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_revoke_outcome.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements AccessLinkRemoteDataSource {}

void main() {
  group('AccessLinkRevocationRepositoryImpl', () {
    late _MockDataSource remote;
    late AccessLinkRevocationRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = AccessLinkRevocationRepositoryImpl(remote);
    });

    void answer(Future<AccessLinkRevokeOutcome> Function() body) =>
        when(() => remote.revoke('l1')).thenAnswer((_) => body());

    // REQ-049: the board cancels João's active link: the data source is asked once
    test('should return the outcome of the data source', () async {
      answer(() async => AccessLinkRevokeOutcome.revoked);

      expect(await repository.revoke('l1'), const Success(AccessLinkRevokeOutcome.revoked));
      verify(() => remote.revoke('l1')).called(1);
    });

    // REQ-049: a refusal, no internet or a server error while canceling become a failure
    test('should return a failure when the data source throws', () async {
      answer(() async => throw const PermissionDeniedException());
      expect(await repository.revoke('l1'), const Failed<AccessLinkRevokeOutcome>(PermissionDenied()));

      answer(() async => throw const NetworkException());
      expect(await repository.revoke('l1'), const Failed<AccessLinkRevokeOutcome>(NetworkFailure()));

      answer(() async => throw const UnexpectedException());
      expect(await repository.revoke('l1'), const Failed<AccessLinkRevokeOutcome>(UnexpectedFailure()));
    });
  });
}
