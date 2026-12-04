import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_error.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_redemption_repository.dart';
import 'package:lions_club_points/features/auth/domain/password_policy.dart';

/// Validates the password and creates the access through the access link.
class RedeemAccessLink {
  const RedeemAccessLink(this._repository);

  final AccessLinkRedemptionRepository _repository;

  /// The first problem of the password, or `null` when it can be saved.
  AccessLinkRedeemError? validate({required String password, required String passwordConfirmation}) {
    // REQ-010
    if (!PasswordPolicy.isLongEnough(password)) return AccessLinkRedeemError.passwordTooShort;
    if (!PasswordPolicy.confirms(password, passwordConfirmation)) return AccessLinkRedeemError.passwordMismatch;
    return null;
  }

  /// Succeeds with `null` when the access was saved, or with the problem that
  /// kept it from being saved. For a member who already has an access, the
  /// server changes its WhatsApp and password.
  // REQ-015, REQ-016
  Future<Result<AccessLinkRedeemError?>> call({
    required String token,
    required String whatsApp,
    required String password,
    required String passwordConfirmation,
  }) async {
    // REQ-010
    final error = validate(password: password, passwordConfirmation: passwordConfirmation);
    if (error != null) return Result.success(error);

    final result = await _repository.redeem(token: token, whatsApp: Fmt.digits(whatsApp), password: password);
    return switch (result) {
      Success(:final value) => Result.success(switch (value) {
        AccessLinkRedeemOutcome.redeemed => null,
        // REQ-012
        AccessLinkRedeemOutcome.whatsAppInUse => AccessLinkRedeemError.whatsAppInUse,
        AccessLinkRedeemOutcome.linkNotValid => AccessLinkRedeemError.linkNotValid,
      }),
      Failed(:final failure) => Result.failure(failure),
    };
  }
}
