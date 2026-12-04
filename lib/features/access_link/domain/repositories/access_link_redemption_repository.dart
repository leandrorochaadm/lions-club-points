import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_outcome.dart';

/// Creates the access of a member through an access link.
abstract interface class AccessLinkRedemptionRepository {
  Future<Result<AccessLinkRedeemOutcome>> redeem({
    required String token,
    required String whatsApp,
    required String password,
  });
}
