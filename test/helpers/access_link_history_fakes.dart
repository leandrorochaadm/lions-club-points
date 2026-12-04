import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_removal_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_history_repository.dart';

class FakeAccessLinkHistoryRepository implements AccessLinkHistoryRepository {
  final List<String> requested = [];
  final List<String> removed = [];

  Result<List<AccessLinkHistoryEntry>> historyResult = const Result.success([]);

  Result<AccessRemovalOutcome> removeResult = const Result.success(AccessRemovalOutcome.removed);

  /// When set, the answer is held until the test completes it.
  Completer<Result<AccessRemovalOutcome>>? held;

  @override
  Future<Result<List<AccessLinkHistoryEntry>>> ofMember(String memberId) {
    requested.add(memberId);
    return Future.value(historyResult);
  }

  @override
  Future<Result<AccessRemovalOutcome>> removeAccess(String linkId) {
    removed.add(linkId);
    return held?.future ?? Future.value(removeResult);
  }
}
