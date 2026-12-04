import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_sign_in_notice.dart';

extension MembershipRequestSignInNoticeLabel on MembershipRequestSignInNotice {
  String get label => switch (this) {
    MembershipRequestSignInNotice.pending => S.signInRequestPending,
    MembershipRequestSignInNotice.rejected => S.signInRequestRejected,
  };
}
