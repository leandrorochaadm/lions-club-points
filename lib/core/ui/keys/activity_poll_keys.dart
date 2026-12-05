import 'package:flutter/foundation.dart';

/// Keys of the screen where the member sees the poll of an activity.
abstract final class ActivityPollAnswerKeys {
  static const Key page = Key('activity-poll-answer-page');
  static const Key notFound = Key('activity-poll-answer-not-found');
  static const Key activityName = Key('activity-poll-answer-activity-name');
  static const Key activityDates = Key('activity-poll-answer-activity-dates');
  static const Key deadline = Key('activity-poll-answer-deadline');
}
