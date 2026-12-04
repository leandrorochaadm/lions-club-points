import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_error.dart';

extension ActivityPollErrorLabel on ActivityPollError {
  String get label => switch (this) {
    // REQ-058
    ActivityPollError.deadlineMissing => S.pollDeadlineMissing,
  };
}
