import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access_deletion_outcome.dart';
import 'package:lions_club_points/features/member_access/domain/repositories/member_access_deletion_repository.dart';

class FakeMemberAccessDeletionRepository implements MemberAccessDeletionRepository {
  int calls = 0;

  Result<MemberAccessDeletionOutcome> result = const Result.success(MemberAccessDeletionOutcome.deleted);

  /// When set, the answer is held until the test completes it.
  Completer<Result<MemberAccessDeletionOutcome>>? held;

  @override
  Future<Result<MemberAccessDeletionOutcome>> deleteMine() {
    calls++;
    return held?.future ?? Future.value(result);
  }
}
