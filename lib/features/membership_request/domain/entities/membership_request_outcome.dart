/// Answer of the database to a submitted membership request.
enum MembershipRequestOutcome {
  submitted('submitted');

  const MembershipRequestOutcome(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static MembershipRequestOutcome fromApi(String value) => values.firstWhere(
    (outcome) => outcome.apiValue == value,
    orElse: () => throw FormatException('Unknown membership request outcome', value),
  );

  final String apiValue;
}
