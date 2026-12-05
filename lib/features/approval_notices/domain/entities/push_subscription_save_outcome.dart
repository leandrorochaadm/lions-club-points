/// Answer of the database to a push subscription being saved.
// REQ-039
enum PushSubscriptionSaveOutcome {
  saved('saved'),
  notBoard('not_board');

  const PushSubscriptionSaveOutcome(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static PushSubscriptionSaveOutcome fromApi(String value) => values.firstWhere(
    (outcome) => outcome.apiValue == value,
    orElse: () => throw FormatException('Unknown push subscription save outcome', value),
  );

  final String apiValue;
}
