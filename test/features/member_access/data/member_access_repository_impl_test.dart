import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/member_access/data/datasources/member_access_remote_data_source.dart';
import 'package:lions_club_points/features/member_access/data/repositories/member_access_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements MemberAccessRemoteDataSource {}

void main() {
  group('MemberAccessRepositoryImpl', () {
    // REQ-001: without internet or with a server error, reading the own access returns a failure
    test('should return a failure when the call fails', () async {
      final remote = _MockRemote();
      final repository = MemberAccessRepositoryImpl(remote);

      when(remote.mine).thenAnswer((_) async => throw const NetworkException());
      expect((await repository.mine()).failureOrNull, isA<NetworkFailure>());

      when(remote.mine).thenAnswer((_) async => throw const UnexpectedException());
      expect((await repository.mine()).failureOrNull, isA<UnexpectedFailure>());
    });

    // REQ-001: a board account has no member access: the repository succeeds with null
    test('should return success with null when there is no access', () async {
      final remote = _MockRemote();
      when(remote.mine).thenAnswer((_) async => null);

      final result = await MemberAccessRepositoryImpl(remote).mine();

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
    });
  });
}
