import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_revoke_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_revocation_repository.dart';

class FakeAccessLinkRevocationRepository implements AccessLinkRevocationRepository {
  final List<String> revoked = [];

  Result<AccessLinkRevokeOutcome> result = const Result.success(AccessLinkRevokeOutcome.revoked);

  /// When set, the answer is held until the test completes it.
  Completer<Result<AccessLinkRevokeOutcome>>? held;

  @override
  Future<Result<AccessLinkRevokeOutcome>> revoke(String linkId) {
    revoked.add(linkId);
    return held?.future ?? Future.value(result);
  }
}
