import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_error.dart';

extension AccessLinkRedeemErrorLabel on AccessLinkRedeemError {
  String get label => switch (this) {
    // REQ-010
    AccessLinkRedeemError.passwordTooShort => S.memberPasswordTooShort,
    AccessLinkRedeemError.passwordMismatch => S.memberPasswordsDoNotMatch,
    // REQ-012
    AccessLinkRedeemError.whatsAppInUse => S.whatsAppInUse,
    // REQ-015
    AccessLinkRedeemError.linkNotValid => S.accessLinkNotValid,
  };
}
