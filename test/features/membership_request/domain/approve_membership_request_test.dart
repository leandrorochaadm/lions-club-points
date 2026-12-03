import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_error.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/approve_membership_request.dart';

import '../../../helpers/membership_decision_fakes.dart';

MembershipRequest _request({MembershipRequestStatus status = MembershipRequestStatus.pending}) => MembershipRequest(
  id: 'r1',
  clubId: 'club-modelo',
  fullName: 'João Silva',
  whatsApp: '69999990001',
  status: status,
  createdAt: DateTime.utc(2026, 12, 3, 23),
);

void main() {
  group('ApproveMembershipRequest', () {
    late FakeMembershipDecisionRepository repository;
    late ApproveMembershipRequest approve;

    setUp(() {
      repository = FakeMembershipDecisionRepository();
      approve = ApproveMembershipRequest(repository);
    });

    // REQ-037: the board approves the request of "João Silva": 1 member created
    test('should approve a pending request', () async {
      final result = await approve(_request());

      expect(repository.approved, ['r1']);
      expect(repository.rejected, isEmpty);
      expect(result, const Success<MembershipDecisionError?>(null));
    });

    // REQ-037: approving the same request twice creates nothing the second time
    test('should return alreadyDecided when the database says so', () async {
      repository.decisionResult = const Result.success(MembershipDecisionOutcome.alreadyDecided);

      final result = await approve(_request());

      expect(repository.approved, ['r1']);
      expect(result, const Success<MembershipDecisionError?>(MembershipDecisionError.alreadyDecided));
    });

    // REQ-037: a request that is no longer pending in the app is not sent to the repository
    test('should not call the repository when the request is not pending', () async {
      for (final status in [MembershipRequestStatus.approved, MembershipRequestStatus.rejected]) {
        final result = await approve(_request(status: status));

        expect(result, const Success<MembershipDecisionError?>(MembershipDecisionError.alreadyDecided));
      }

      expect(repository.approved, isEmpty);
      expect(repository.rejected, isEmpty);
    });

    // REQ-037: without internet the decision returns the failure
    test('should pass the failure of the repository on', () async {
      repository.decisionResult = const Result.failure(NetworkFailure());

      final result = await approve(_request());

      expect(result, const Failed<MembershipDecisionError?>(NetworkFailure()));
    });
  });
}
