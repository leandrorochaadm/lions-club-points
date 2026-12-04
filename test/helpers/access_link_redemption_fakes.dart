import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_redemption_repository.dart';

class FakeAccessLinkRedemptionRepository implements AccessLinkRedemptionRepository {
  final List<({String token, String whatsApp, String password})> calls = [];

  Result<AccessLinkRedeemOutcome> result = const Result.success(AccessLinkRedeemOutcome.redeemed);

  /// When set, the answer is held until the test completes it.
  Completer<Result<AccessLinkRedeemOutcome>>? held;

  @override
  Future<Result<AccessLinkRedeemOutcome>> redeem({
    required String token,
    required String whatsApp,
    required String password,
  }) {
    calls.add((token: token, whatsApp: whatsApp, password: password));
    return held?.future ?? Future.value(result);
  }
}
