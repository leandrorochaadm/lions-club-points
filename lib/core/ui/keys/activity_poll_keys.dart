import 'package:flutter/foundation.dart';

/// Keys of the screen where the member sees the poll of an activity.
abstract final class ActivityPollAnswerKeys {
  static const Key page = Key('activity-poll-answer-page');
  static const Key notFound = Key('activity-poll-answer-not-found');
  static const Key activityName = Key('activity-poll-answer-activity-name');
  static const Key activityDates = Key('activity-poll-answer-activity-dates');
  static const Key deadline = Key('activity-poll-answer-deadline');
  static const Key closed = Key('activity-poll-answer-closed');
  static const Key canceled = Key('activity-poll-answer-canceled'); // REQ-066
  static const Key form = Key('activity-poll-answer-form');
  static const Key choiceError = Key('activity-poll-answer-choice-error');
  static const Key guestCount = Key('activity-poll-answer-guest-count');
  static const Key sendButton = Key('activity-poll-answer-send');
  static const Key formError = Key('activity-poll-answer-form-error');
  static const Key responseError = Key('activity-poll-answer-response-error');

  static Key day(DateTime day) => Key('activity-poll-answer-day-${_date(day)}');

  static Key choice(DateTime day, String choiceApiValue) =>
      Key('activity-poll-answer-choice-${_date(day)}-$choiceApiValue');

  static String _date(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
}

/// Keys of the banner with the situation of the poll on the card of an activity.
// REQ-090
abstract final class PollStatusBannerKeys {
  static const Key banner = Key('poll-status-banner');
  static const Key label = Key('poll-status-banner-label');
  static const Key deadline = Key('poll-status-banner-deadline');
}

/// Keys of the screen where the board sees the answers to the poll of an activity.
// REQ-067
abstract final class ActivityPollResultKeys {
  static const Key page = Key('activity-poll-result-page');
  static const Key total = Key('activity-poll-result-total');
  static const Key answeredCount = Key('activity-poll-result-answered-count');

  static Key day(DateTime day) => Key('activity-poll-result-day-${ActivityPollAnswerKeys._date(day)}');

  /// REQ-068: the members without response.
  static const Key allResponded = Key('activity-poll-result-all-responded');
  static Key noResponse(String memberId) => Key('activity-poll-result-no-response-$memberId');
  static Key call(String memberId) => Key('activity-poll-result-call-$memberId');
  static Key whatsApp(String memberId) => Key('activity-poll-result-whatsapp-$memberId');

  /// REQ-069: the board marks the answer of a member.
  static const Key markSheet = Key('activity-poll-result-mark-sheet');
  static Key mark(String memberId) => Key('activity-poll-result-mark-$memberId');

  /// REQ-070: the board copies or sends the poll link.
  static const Key copyLink = Key('activity-poll-result-copy-link');
  static const Key sendLink = Key('activity-poll-result-send-link');
}
