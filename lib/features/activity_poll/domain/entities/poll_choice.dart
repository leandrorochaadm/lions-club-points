/// Answer of a member for a day of the poll.
// REQ-062: the only answers are "going" and "not going"
enum PollChoice {
  going('going'),
  notGoing('not_going');

  const PollChoice(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static PollChoice fromApi(String value) => values.firstWhere(
    (choice) => choice.apiValue == value,
    orElse: () => throw FormatException('Unknown poll choice', value),
  );

  final String apiValue;
}
