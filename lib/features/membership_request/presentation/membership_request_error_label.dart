import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_error.dart';

extension MembershipRequestErrorLabel on MembershipRequestError {
  String get label => switch (this) {
    MembershipRequestError.fullNameMissing => S.needsFullName,
    MembershipRequestError.passwordTooShort => S.memberPasswordTooShort,
    MembershipRequestError.passwordMismatch => S.memberPasswordsDoNotMatch,
    MembershipRequestError.duplicateName => S.duplicateMemberName,
    MembershipRequestError.whatsAppInUse => S.whatsAppInUse,
  };
}
