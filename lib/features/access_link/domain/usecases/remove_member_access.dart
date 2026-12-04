import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_removal_error.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_removal_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_history_repository.dart';

/// The board removes the access created by a used link.
class RemoveMemberAccess {
  const RemoveMemberAccess(this._repository);

  final AccessLinkHistoryRepository _repository;

  /// A `null` value means the access was removed.
  // REQ-050
  Future<Result<AccessRemovalError?>> call(AccessLinkHistoryEntry entry) async {
    if (!entry.canRemoveAccess) return const Result.success(AccessRemovalError.noAccess);

    return switch (await _repository.removeAccess(entry.link.id)) {
      Success(:final value) => Result.success(switch (value) {
        AccessRemovalOutcome.removed => null,
        AccessRemovalOutcome.noAccess => AccessRemovalError.noAccess,
      }),
      Failed(:final failure) => Result.failure(failure),
    };
  }
}
