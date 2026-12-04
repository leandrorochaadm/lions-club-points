/// Answer of the database to an access removal.
enum AccessRemovalOutcome {
  // REQ-050
  removed('removed'),
  noAccess('no_access');

  const AccessRemovalOutcome(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static AccessRemovalOutcome fromApi(String value) => values.firstWhere(
    (outcome) => outcome.apiValue == value,
    orElse: () => throw FormatException('Unknown access removal outcome', value),
  );

  final String apiValue;
}
