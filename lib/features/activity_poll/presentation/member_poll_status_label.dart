import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/member_poll_status.dart';

// REQ-090
extension MemberPollStatusLabel on MemberPollStatus {
  String get label => switch (this) {
    MemberPollStatus.notAnswered => S.pollStatusNotAnswered,
    MemberPollStatus.answered => S.pollStatusAnswered,
    MemberPollStatus.closed => S.pollStatusClosed,
    MemberPollStatus.canceled => S.memberActivityCanceled,
  };
}
