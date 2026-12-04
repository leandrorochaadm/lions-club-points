import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_error.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/redeem_access_link.dart';

import '../../../helpers/access_link_redemption_fakes.dart';

void main() {
  group('RedeemAccessLink replacing an existing access', () {
    late FakeAccessLinkRedemptionRepository repository;
    late RedeemAccessLink redeemAccessLink;

    setUp(() {
      repository = FakeAccessLinkRedemptionRepository();
      redeemAccessLink = RedeemAccessLink(repository);
    });

    Future<Result<AccessLinkRedeemError?>> redeem({String whatsApp = '69999990001'}) => redeemAccessLink(
      token: 'tok-joao',
      whatsApp: whatsApp,
      password: 'abcdefgh',
      passwordConfirmation: 'abcdefgh',
    );

    // REQ-016: João forgot the password and uses a new link with the same (69) 99999-0001 and a new password
    test('should succeed with null when an existing access gets a new password', () async {
      final result = await redeem();

      expect(result, const Success<AccessLinkRedeemError?>(null));
      expect(repository.calls, [(token: 'tok-joao', whatsApp: '69999990001', password: 'abcdefgh')]);
    });

    // REQ-016: João changes to the number (69) 98888-0001 through the link
    test('should send the new number digits when the access changes number', () async {
      final result = await redeem(whatsApp: '(69) 98888-0001');

      expect(result, const Success<AccessLinkRedeemError?>(null));
      expect(repository.calls.single.whatsApp, '69988880001');
    });

    // REQ-016: changing to a number already in use is not saved
    test('should return whatsAppInUse when the new number is taken', () async {
      repository.result = const Result.success(AccessLinkRedeemOutcome.whatsAppInUse);

      final result = await redeem(whatsApp: '69988880002');

      expect(result, const Success<AccessLinkRedeemError?>(AccessLinkRedeemError.whatsAppInUse));
    });

    // REQ-016: without internet the change is not saved and the failure reaches the screen
    test('should pass the failure through when the redeem fails', () async {
      repository.result = const Result.failure(NetworkFailure());

      final result = await redeem();

      expect(result, const Failed<AccessLinkRedeemError?>(NetworkFailure()));
    });
  });
}
