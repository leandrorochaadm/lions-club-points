import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';

// REQ-062
extension PollAnswerErrorLabel on PollAnswerError {
  String get label => switch (this) {
    PollAnswerError.choiceMissing => S.pollChoiceMissing,
    PollAnswerError.guestCountMissing => S.pollGuestCountMissing,
    PollAnswerError.pollNotFound => S.pollNotFound,
    PollAnswerError.pollClosed => S.pollClosed, // REQ-063
    PollAnswerError.activityCanceled => S.pollActivityCanceled, // REQ-066
  };
}
