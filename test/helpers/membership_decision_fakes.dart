import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/repositories/membership_decision_repository.dart';

class FakeMembershipDecisionRepository implements MembershipDecisionRepository {
  final List<String> approved = [];
  final List<String> rejected = [];

  Result<List<MembershipRequest>> pendingResult = const Result.success(<MembershipRequest>[]);

  Result<MembershipDecisionOutcome> decisionResult = const Result.success(MembershipDecisionOutcome.decided);

  /// When set, the answer of a decision is held until the test completes it.
  Completer<Result<MembershipDecisionOutcome>>? held;

  @override
  Future<Result<List<MembershipRequest>>> pending() async => pendingResult;

  @override
  Future<Result<MembershipDecisionOutcome>> approve(String requestId) {
    approved.add(requestId);
    return held?.future ?? Future.value(decisionResult);
  }

  @override
  Future<Result<MembershipDecisionOutcome>> reject(String requestId) {
    rejected.add(requestId);
    return held?.future ?? Future.value(decisionResult);
  }
}
