import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_sign_in_notice.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/check_membership_request_on_sign_in.dart';

import '../../../helpers/membership_request_sign_in_fakes.dart';

void main() {
  group('CheckMembershipRequestOnSignIn with a rejected request', () {
    // REQ-003: Carlos, rejected, signs in with WhatsApp (69) 99999-0004 and the right password: stays on the sign in
    // screen, 0 sign-ins, rejected request notice
    test('should give the rejected notice when the request was rejected', () async {
      final repository = FakeMembershipRequestSignInRepository()
        ..result = const Result.success(MembershipRequestStatus.rejected);
      final check = CheckMembershipRequestOnSignIn(repository);

      final result = await check(whatsApp: '69999990004', password: 'abcdefgh');

      expect(result, const Success<MembershipRequestSignInNotice?>(MembershipRequestSignInNotice.rejected));
      expect(repository.calls, [(whatsApp: '69999990004', password: 'abcdefgh')]);
    });

    // REQ-003: only a rejected request gives the rejected notice
    test('should give the rejected notice only for a rejected request', () {
      expect(
        CheckMembershipRequestOnSignIn.rejectedNoticeFor(MembershipRequestStatus.rejected),
        MembershipRequestSignInNotice.rejected,
      );
      expect(CheckMembershipRequestOnSignIn.rejectedNoticeFor(MembershipRequestStatus.pending), isNull);
      expect(CheckMembershipRequestOnSignIn.rejectedNoticeFor(MembershipRequestStatus.approved), isNull);
      expect(CheckMembershipRequestOnSignIn.rejectedNoticeFor(null), isNull);
    });
  });
}
