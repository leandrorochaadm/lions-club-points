import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/member_access/domain/repositories/member_access_deletion_repository.dart';

/// Deletes the access of the signed-in member. Success means the access no longer exists.
class DeleteMyMemberAccess {
  const DeleteMyMemberAccess(this._repository);

  final MemberAccessDeletionRepository _repository;

  // REQ-033
  Future<Result<void>> call() async => switch (await _repository.deleteMine()) {
    // An access already gone is, for the member, the same result.
    Success() => const Result<void>.success(null),
    Failed(:final failure) => Result<void>.failure(failure),
  };
}
