import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';

/// Decisions of the board about membership requests.
abstract interface class MembershipDecisionRepository {
  Future<Result<List<MembershipRequest>>> pending();

  Future<Result<MembershipDecisionOutcome>> approve(String requestId);

  Future<Result<MembershipDecisionOutcome>> reject(String requestId);
}
