import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_error.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:lions_club_points/features/membership_request/domain/repositories/membership_decision_repository.dart';

/// Approves a pending membership request.
class ApproveMembershipRequest {
  const ApproveMembershipRequest(this._repository);

  final MembershipDecisionRepository _repository;

  // REQ-037
  Future<Result<MembershipDecisionError?>> call(MembershipRequest request) async {
    if (request.status != MembershipRequestStatus.pending) {
      return const Result.success(MembershipDecisionError.alreadyDecided);
    }

    return switch (await _repository.approve(request.id)) {
      Success(:final value) => Result.success(switch (value) {
        MembershipDecisionOutcome.decided => null,
        MembershipDecisionOutcome.alreadyDecided => MembershipDecisionError.alreadyDecided,
      }),
      Failed(:final failure) => Result.failure(failure),
    };
  }
}
