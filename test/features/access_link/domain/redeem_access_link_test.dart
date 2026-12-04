import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_error.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/redeem_access_link.dart';

import '../../../helpers/access_link_redemption_fakes.dart';

void main() {
  group('RedeemAccessLink', () {
    late FakeAccessLinkRedemptionRepository repository;
    late RedeemAccessLink redeemAccessLink;

    setUp(() {
      repository = FakeAccessLinkRedemptionRepository();
      redeemAccessLink = RedeemAccessLink(repository);
    });

    Future<Result<AccessLinkRedeemError?>> redeem({
      String whatsApp = '69999990001',
      String password = 'abcdefgh',
      String? passwordConfirmation,
    }) => redeemAccessLink(
      token: 'tok-joao',
      whatsApp: whatsApp,
      password: password,
      passwordConfirmation: passwordConfirmation ?? password,
    );

    // REQ-015: link of João Silva saved with (69) 99999-0001 and a password of 8 characters: 1 access saved
    test('should succeed with null and send the digits when the link is redeemed', () async {
      final result = await redeem();

      expect(result, const Success<AccessLinkRedeemError?>(null));
      expect(repository.calls, [(token: 'tok-joao', whatsApp: '69999990001', password: 'abcdefgh')]);
    });

    // REQ-015: the WhatsApp typed as "(69) 99999-0001" is sent with digits only
    test('should send only digits when the WhatsApp has a mask', () async {
      await redeem(whatsApp: '(69) 99999-0001');

      expect(repository.calls.single.whatsApp, '69999990001');
    });

    // REQ-015: with the rules of REQ-010, a password of 7 characters "abcdefg" is not saved
    test('should return passwordTooShort when the password has 7 characters', () async {
      final result = await redeem(password: 'abcdefg');

      expect(result, const Success<AccessLinkRedeemError?>(AccessLinkRedeemError.passwordTooShort));
      expect(repository.calls, isEmpty);
    });

    // REQ-015: with the rules of REQ-010, the password "12345678", only digits, is accepted
    test('should accept a password of 8 digits', () async {
      final result = await redeem(password: '12345678');

      expect(result, const Success<AccessLinkRedeemError?>(null));
      expect(repository.calls.single.password, '12345678');
    });

    // REQ-015: with the rules of REQ-010, password "abcdefgh" and again "abcdefgx" is not saved
    test('should return passwordMismatch when the confirmation differs', () async {
      final result = await redeem(passwordConfirmation: 'abcdefgx');

      expect(result, const Success<AccessLinkRedeemError?>(AccessLinkRedeemError.passwordMismatch));
      expect(repository.calls, isEmpty);
    });

    // REQ-015: the screen gets the first problem of the password: too short comes before the confirmation
    test('should validate the length before the confirmation', () {
      expect(
        redeemAccessLink.validate(password: 'abcdefg', passwordConfirmation: 'abcdefx'),
        AccessLinkRedeemError.passwordTooShort,
      );
      expect(
        redeemAccessLink.validate(password: 'abcdefgh', passwordConfirmation: 'abcdefgx'),
        AccessLinkRedeemError.passwordMismatch,
      );
      expect(redeemAccessLink.validate(password: 'abcdefgh', passwordConfirmation: 'abcdefgh'), isNull);
    });

    // REQ-015: with the rules of REQ-012, a number of another access is not saved
    test('should return whatsAppInUse when the database says the number is in use', () async {
      repository.result = const Result.success(AccessLinkRedeemOutcome.whatsAppInUse);

      final result = await redeem(whatsApp: '69988880002');

      expect(result, const Success<AccessLinkRedeemError?>(AccessLinkRedeemError.whatsAppInUse));
    });

    // REQ-015: a link already used and opened again with another number saves nothing
    test('should return linkNotValid when the database says the link is not valid', () async {
      repository.result = const Result.success(AccessLinkRedeemOutcome.linkNotValid);

      final result = await redeem(whatsApp: '69999990005');

      expect(result, const Success<AccessLinkRedeemError?>(AccessLinkRedeemError.linkNotValid));
    });

    // REQ-015: without internet or with a server error the access is not saved and the failure reaches the screen
    test('should pass the failure on when the repository fails', () async {
      for (final failure in const <Failure>[NetworkFailure(), UnexpectedFailure()]) {
        repository.result = Result.failure(failure);

        final result = await redeem();

        expect(result, Failed<AccessLinkRedeemError?>(failure));
      }
    });
  });
}
