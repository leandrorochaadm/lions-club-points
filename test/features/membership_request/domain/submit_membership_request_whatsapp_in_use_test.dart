import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_error.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/submit_membership_request.dart';

import '../../../helpers/club_lookup_fakes.dart';
import '../../../helpers/membership_request_fakes.dart';

void main() {
  group('SubmitMembershipRequest WhatsApp in use', () {
    // REQ-012: Maria asks to sign up with (69) 99999-0001, which belongs to João's access: 0 requests, 1 number in use notice
    test('should return whatsAppInUse when the database finds the number in use', () async {
      final repository = FakeMembershipRequestRepository()
        ..result = const Result.success(MembershipRequestOutcome.whatsAppInUse);

      final result = await SubmitMembershipRequest(repository)(
        clubId: clubDe.id,
        fullName: 'Maria Souza',
        whatsApp: '(69) 99999-0001',
        password: 'abcdefgh',
        passwordConfirmation: 'abcdefgh',
      );

      expect(result, const Success<MembershipRequestError?>(MembershipRequestError.whatsAppInUse));
      expect(repository.calls, hasLength(1));
    });
  });
}
