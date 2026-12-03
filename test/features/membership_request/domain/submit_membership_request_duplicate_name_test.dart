import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_error.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/submit_membership_request.dart';

import '../../../helpers/club_lookup_fakes.dart';
import '../../../helpers/membership_request_fakes.dart';

void main() {
  group('SubmitMembershipRequest duplicate name', () {
    // REQ-011: "Maria Souza" active in the Club, a new person asks for "Maria Souza": 0 requests, 1 duplicate name notice
    test('should return duplicateName when the database finds the same name', () async {
      final repository = FakeMembershipRequestRepository()
        ..result = const Result.success(MembershipRequestOutcome.duplicateName);

      final result = await SubmitMembershipRequest(repository)(
        clubId: clubDe.id,
        fullName: 'Maria Souza',
        whatsApp: '(69) 99999-0001',
        password: 'abcdefgh',
        passwordConfirmation: 'abcdefgh',
      );

      expect(result, const Success<MembershipRequestError?>(MembershipRequestError.duplicateName));
      expect(repository.calls, hasLength(1));
    });
  });
}
