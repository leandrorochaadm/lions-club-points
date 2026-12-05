/// Why a poll answer was refused.
enum PollAnswerError {
  // REQ-062
  choiceMissing('choice_missing'),

  // REQ-062
  guestCountMissing('guest_count_missing'),

  pollNotFound('poll_not_found'),

  // REQ-063
  pollClosed('poll_closed'),

  // REQ-066
  activityCanceled('activity_canceled');

  const PollAnswerError(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static PollAnswerError fromApi(String value) => values.firstWhere(
    (error) => error.apiValue == value,
    orElse: () => throw FormatException('Unknown poll answer error', value),
  );

  final String apiValue;
}
