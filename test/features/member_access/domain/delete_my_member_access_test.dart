import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access_deletion_outcome.dart';
import 'package:lions_club_points/features/member_access/domain/usecases/delete_my_member_access.dart';

import '../../../helpers/member_access_deletion_fakes.dart';

void main() {
  group('DeleteMyMemberAccess', () {
    late FakeMemberAccessDeletionRepository repository;
    late DeleteMyMemberAccess deleteMyMemberAccess;

    setUp(() {
      repository = FakeMemberAccessDeletionRepository();
      deleteMyMemberAccess = DeleteMyMemberAccess(repository);
    });

    // REQ-033: João deletes his access
    test('should delete the own access', () async {
      final result = await deleteMyMemberAccess();

      expect(result, isA<Success<void>>());
      expect(repository.calls, 1);
    });

    // REQ-033: an access already deleted elsewhere or removed by the board counts as deleted
    test('should treat an access already gone as deleted', () async {
      repository.result = const Result.success(MemberAccessDeletionOutcome.noAccess);

      expect(await deleteMyMemberAccess(), isA<Success<void>>());
      expect(repository.calls, 1);
    });

    // REQ-033: without internet the access is not reported as deleted
    test('should pass the failure on', () async {
      repository.result = const Result.failure(NetworkFailure());

      final result = await deleteMyMemberAccess();

      expect(result.failureOrNull, const NetworkFailure());
    });
  });
}
