import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_sign_in_notice.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/check_membership_request_on_sign_in.dart';

import '../../../helpers/membership_request_sign_in_fakes.dart';

void main() {
  group('CheckMembershipRequestOnSignIn', () {
    late FakeMembershipRequestSignInRepository repository;
    late CheckMembershipRequestOnSignIn check;

    setUp(() {
      repository = FakeMembershipRequestSignInRepository();
      check = CheckMembershipRequestOnSignIn(repository);
    });

    Future<Result<MembershipRequestSignInNotice?>> run() => check(whatsApp: '69999990001', password: 'abcdefgh');

    // REQ-002: João finished signing up on the night of 12/03 and tries to sign in on 12/04 before the approval: stays
    // on the sign in screen, 0 sign-ins, awaiting approval notice
    test('should give the pending notice when the request awaits approval', () async {
      repository.result = const Result.success(MembershipRequestStatus.pending);

      final result = await run();

      expect(result, const Success<MembershipRequestSignInNotice?>(MembershipRequestSignInNotice.pending));
      expect(repository.calls, [(whatsApp: '69999990001', password: 'abcdefgh')]);
    });

    // REQ-002: an approved or rejected request gives no awaiting approval notice
    test('should give no notice when the request is approved or rejected', () {
      expect(CheckMembershipRequestOnSignIn.noticeFor(MembershipRequestStatus.approved), isNull);
      expect(CheckMembershipRequestOnSignIn.noticeFor(MembershipRequestStatus.rejected), isNull);
    });

    // REQ-002: wrong password or a number without request gives no notice
    test('should give no notice when no request matches', () async {
      repository.result = const Result.success(null);

      final result = await run();

      expect(result, const Success<MembershipRequestSignInNotice?>(null));
      expect(CheckMembershipRequestOnSignIn.noticeFor(null), isNull);
    });

    // REQ-002: the request check fails (no internet, server error): the failure reaches the screen
    test('should pass the failure through', () async {
      repository.result = const Result.failure(NetworkFailure());

      final result = await run();

      expect(result, const Failed<MembershipRequestSignInNotice?>(NetworkFailure()));
    });
  });
}
