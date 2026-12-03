import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/data/datasources/membership_decision_remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/data/repositories/membership_decision_repository_impl.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements MembershipDecisionRemoteDataSource {}

void main() {
  group('MembershipDecisionRepositoryImpl', () {
    late _MockDataSource remote;
    late MembershipDecisionRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = MembershipDecisionRepositoryImpl(remote);
    });

    // REQ-037: each decision reaches the data source once, with the request id
    test('should return the outcome of the data source', () async {
      when(() => remote.approve('r1')).thenAnswer((_) async => MembershipDecisionOutcome.decided);
      when(() => remote.reject('r2')).thenAnswer((_) async => MembershipDecisionOutcome.alreadyDecided);

      expect(await repository.approve('r1'), const Success(MembershipDecisionOutcome.decided));
      expect(await repository.reject('r2'), const Success(MembershipDecisionOutcome.alreadyDecided));
      verify(() => remote.approve('r1')).called(1);
      verify(() => remote.reject('r2')).called(1);
    });

    // REQ-037: without internet or with a server error the repository returns a failure
    test('should return a failure when the data source throws', () async {
      when(() => remote.pending()).thenAnswer((_) async => throw const NetworkException());
      when(() => remote.approve('r1')).thenAnswer((_) async => throw const NetworkException());
      when(() => remote.reject('r1')).thenAnswer((_) async => throw const PermissionDeniedException());

      final pending = await repository.pending();

      expect(pending, const Failed<List<MembershipRequest>>(NetworkFailure()));
      expect(await repository.approve('r1'), const Failed<MembershipDecisionOutcome>(NetworkFailure()));
      expect(await repository.reject('r1'), const Failed<MembershipDecisionOutcome>(PermissionDenied()));
    });
  });
}
