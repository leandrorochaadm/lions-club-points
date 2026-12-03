/// Answer of the database to an approval or rejection.
// REQ-037
enum MembershipDecisionOutcome {
  decided('decided'),
  alreadyDecided('already_decided');

  const MembershipDecisionOutcome(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static MembershipDecisionOutcome fromApi(String value) => values.firstWhere(
    (outcome) => outcome.apiValue == value,
    orElse: () => throw FormatException('Unknown membership decision outcome', value),
  );

  final String apiValue;
}
