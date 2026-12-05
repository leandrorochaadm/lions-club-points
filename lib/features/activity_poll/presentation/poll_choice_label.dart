import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';

// REQ-062
extension PollChoiceLabel on PollChoice {
  String get label => switch (this) {
    PollChoice.going => S.pollGoing,
    PollChoice.notGoing => S.pollNotGoing,
  };
}
