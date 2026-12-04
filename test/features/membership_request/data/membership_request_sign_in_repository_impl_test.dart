import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/data/datasources/membership_request_remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/data/repositories/membership_request_sign_in_repository_impl.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements MembershipRequestRemoteDataSource {}

void main() {
  group('MembershipRequestSignInRepositoryImpl', () {
    late _MockDataSource remote;
    late MembershipRequestSignInRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = MembershipRequestSignInRepositoryImpl(remote);
    });

    Future<MembershipRequestStatus?> remoteStatus() =>
        remote.signInStatus(whatsApp: '69999990001', password: 'abcdefgh');

    Future<Result<MembershipRequestStatus?>> status() =>
        repository.signInStatus(whatsApp: '69999990001', password: 'abcdefgh');

    // REQ-002: João's request awaits approval: the repository returns pending
    test('should return the status of the data source', () async {
      when(remoteStatus).thenAnswer((_) async => MembershipRequestStatus.pending);

      final result = await status();

      expect(result, const Success<MembershipRequestStatus?>(MembershipRequestStatus.pending));
      verify(remoteStatus).called(1);
    });

    // REQ-002: without internet the check returns a network failure
    test('should return a failure when the data source throws', () async {
      when(remoteStatus).thenAnswer((_) async => throw const NetworkException());

      final result = await status();

      expect(result, const Failed<MembershipRequestStatus?>(NetworkFailure()));
    });
  });
}
