import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_error.dart';

extension MembershipDecisionErrorLabel on MembershipDecisionError {
  String get label => switch (this) {
    MembershipDecisionError.alreadyDecided => S.membershipRequestAlreadyDecided,
  };
}
