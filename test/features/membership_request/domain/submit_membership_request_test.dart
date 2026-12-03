import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_error.dart';
import 'package:lions_club_points/features/membership_request/domain/usecases/submit_membership_request.dart';

import '../../../helpers/club_lookup_fakes.dart';
import '../../../helpers/membership_request_fakes.dart';

void main() {
  group('SubmitMembershipRequest', () {
    late FakeMembershipRequestRepository repository;
    late SubmitMembershipRequest submitMembershipRequest;

    setUp(() {
      repository = FakeMembershipRequestRepository();
      submitMembershipRequest = SubmitMembershipRequest(repository);
    });

    Future<Result<MembershipRequestError?>> submit({
      String fullName = 'João Silva',
      String password = 'abcdefgh',
      String? passwordConfirmation,
    }) => submitMembershipRequest(
      clubId: clubDe.id,
      fullName: fullName,
      whatsApp: '(69) 99999-0001',
      password: password,
      passwordConfirmation: passwordConfirmation ?? password,
    );

    void expectSubmittedOnce(Result<MembershipRequestError?> result, {required String password}) {
      expect(result, const Success<MembershipRequestError?>(null));
      expect(repository.calls, [
        (clubId: 'club-de', fullName: 'João Silva', whatsApp: '69999990001', password: password),
      ]);
    }

    // REQ-010: "João Silva", (69) 99999-0001, password "abcdefg" with 7 characters: 0 requests, short password notice
    test('should refuse with passwordTooShort when the password has 7 characters', () async {
      final result = await submit(password: 'abcdefg');

      expect(result, const Success<MembershipRequestError?>(MembershipRequestError.passwordTooShort));
      expect(repository.calls, isEmpty);
    });

    // REQ-010: "João Silva", (69) 99999-0001, password "abcdefgh" with 8 characters, repeated equal: 1 request sent
    test('should submit once when the password has 8 characters', () async {
      final result = await submit(password: 'abcdefgh');

      expectSubmittedOnce(result, password: 'abcdefgh');
    });

    // REQ-010: "João Silva", (69) 99999-0001, password "abcdefghi" with 9 characters, repeated equal: 1 request sent
    test('should submit once when the password has 9 characters', () async {
      final result = await submit(password: 'abcdefghi');

      expectSubmittedOnce(result, password: 'abcdefghi');
    });

    // REQ-010: password "12345678" with 8 characters, only digits: 1 request sent
    test('should submit once when the password has only digits', () async {
      final result = await submit(password: '12345678');

      expectSubmittedOnce(result, password: '12345678');
    });

    // REQ-010: password "abcdefgh" and repeated password "abcdefgx": 0 requests, "As senhas não são iguais."
    test('should refuse with passwordMismatch when the confirmation differs', () async {
      final result = await submit(password: 'abcdefgh', passwordConfirmation: 'abcdefgx');

      expect(result, const Success<MembershipRequestError?>(MembershipRequestError.passwordMismatch));
      expect(repository.calls, isEmpty);
    });

    // REQ-010: name "João" without a surname: 0 requests, 1 notice asking for name and surname
    test('should refuse with fullNameMissing when the name has no surname', () async {
      final result = await submit(fullName: 'João');

      expect(result, const Success<MembershipRequestError?>(MembershipRequestError.fullNameMissing));
      expect(repository.calls, isEmpty);
    });

    // REQ-010: name with extra spaces "  João   Silva " is sent as "João Silva"
    test('should send the normalized full name', () async {
      final result = await submit(fullName: '  João   Silva ');

      expectSubmittedOnce(result, password: 'abcdefgh');
    });

    // REQ-010: without internet the request is not sent and the network failure comes back
    test('should return the failure when the repository fails', () async {
      repository.result = const Result.failure(NetworkFailure());

      final result = await submit();

      expect(result, const Failed<MembershipRequestError?>(NetworkFailure()));
    });

    // REQ-010: the first problem is reported in the order name, password length, confirmation
    test('should validate in the order name, length and confirmation', () {
      expect(
        submitMembershipRequest.validate(fullName: 'João', password: 'abc', passwordConfirmation: 'abd'),
        MembershipRequestError.fullNameMissing,
      );
      expect(
        submitMembershipRequest.validate(fullName: 'João Silva', password: 'abc', passwordConfirmation: 'abd'),
        MembershipRequestError.passwordTooShort,
      );
      expect(
        submitMembershipRequest.validate(
          fullName: 'João Silva',
          password: 'abcdefgh',
          passwordConfirmation: 'abcdefgh',
        ),
        isNull,
      );
    });
  });
}
