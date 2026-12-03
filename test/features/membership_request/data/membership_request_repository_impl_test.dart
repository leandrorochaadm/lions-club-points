import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/data/datasources/membership_request_remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/data/repositories/membership_request_repository_impl.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_outcome.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements MembershipRequestRemoteDataSource {}

void main() {
  group('MembershipRequestRepositoryImpl', () {
    late _MockDataSource remote;
    late MembershipRequestRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = MembershipRequestRepositoryImpl(remote);
    });

    Future<MembershipRequestOutcome> remoteSubmit() => remote.submit(
      clubId: 'club-de',
      fullName: 'João Silva',
      whatsApp: '69999990001',
      password: 'abcdefgh',
    );

    Future<Result<MembershipRequestOutcome>> submit() => repository.submit(
      clubId: 'club-de',
      fullName: 'João Silva',
      whatsApp: '69999990001',
      password: 'abcdefgh',
    );

    // REQ-010: the request of "João Silva" is sent once and comes back as submitted
    test('should return the outcome of the data source', () async {
      when(remoteSubmit).thenAnswer((_) async => MembershipRequestOutcome.submitted);

      final result = await submit();

      expect(result, const Success<MembershipRequestOutcome>(MembershipRequestOutcome.submitted));
      verify(remoteSubmit).called(1);
    });

    // REQ-010: without internet sending the request returns a network failure
    test('should return a failure when the data source throws', () async {
      when(remoteSubmit).thenAnswer((_) async => throw const NetworkException());

      final result = await submit();

      expect(result, const Failed<MembershipRequestOutcome>(NetworkFailure()));
    });
  });
}
