import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_error.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/submit_membership_request.dart';

import '../../../helpers/club_lookup_fakes.dart';
import '../../../helpers/membership_request_fakes.dart';

void main() {
  group('SubmitMembershipRequest after rejection', () {
    late FakeMembershipRequestRepository repository;

    setUp(() => repository = FakeMembershipRequestRepository());

    Future<Result<MembershipRequestError?>> submitCarlos(String clubId) => SubmitMembershipRequest(repository)(
      clubId: clubId,
      fullName: 'Carlos Pereira',
      whatsApp: '(69) 99999-0004',
      password: 'abcdefgh',
      passwordConfirmation: 'abcdefgh',
    );

    // REQ-014: Carlos, rejected in the wrong club, asks to sign up in the right club: 1 waiting request
    test('should send the new request when the previous one was rejected in another club', () async {
      final first = await submitCarlos(clubCentro.id);
      final second = await submitCarlos(clubDe.id);

      expect(first, const Success<MembershipRequestError?>(null));
      expect(second, const Success<MembershipRequestError?>(null));
      expect(repository.calls, hasLength(2));
      expect(repository.calls.last, (
        clubId: 'club-de',
        fullName: 'Carlos Pereira',
        whatsApp: '69999990004',
        password: 'abcdefgh',
      ));
    });

    // REQ-014: Carlos, rejected in "Lions Clube de Ji-Paraná", asks again in that club three months later: 1 waiting request, approved by the board, 1 new member
    test('should send the new request again to the same club', () async {
      final first = await submitCarlos(clubDe.id);
      final second = await submitCarlos(clubDe.id);

      expect(first, const Success<MembershipRequestError?>(null));
      expect(second, const Success<MembershipRequestError?>(null));
      expect(repository.calls.map((call) => call.clubId), [clubDe.id, clubDe.id]);
    });
  });
}
