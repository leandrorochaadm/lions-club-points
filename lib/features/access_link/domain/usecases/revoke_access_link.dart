import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_revoke_error.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_revoke_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_revocation_repository.dart';

/// Cancels an access link that is still active.
class RevokeAccessLink {
  const RevokeAccessLink(this._repository);

  final AccessLinkRevocationRepository _repository;

  /// Succeeds with `null` when the link was canceled, or with the problem that
  /// kept it from being canceled.
  // REQ-049
  Future<Result<AccessLinkRevokeError?>> call(AccessLink link, DateTime now) async {
    if (!link.canRevokeAt(now)) return const Result.success(AccessLinkRevokeError.notActive);

    final result = await _repository.revoke(link.id);
    return switch (result) {
      Success(:final value) => Result.success(switch (value) {
        AccessLinkRevokeOutcome.revoked => null,
        // Used or expired in the meantime.
        AccessLinkRevokeOutcome.notActive => AccessLinkRevokeError.notActive,
      }),
      Failed(:final failure) => Result.failure(failure),
    };
  }
}
