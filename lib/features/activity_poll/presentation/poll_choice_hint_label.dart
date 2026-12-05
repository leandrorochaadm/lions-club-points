import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';

/// How the board reads a member's answer beside a pending attendance.
// REQ-085
extension PollChoiceHintLabel on PollChoice {
  String get hintLabel => switch (this) {
    PollChoice.going => S.saidGoing,
    PollChoice.notGoing => S.saidNotGoing,
  };
}
