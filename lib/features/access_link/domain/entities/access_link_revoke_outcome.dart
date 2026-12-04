/// Answer of the database to an access link cancellation.
enum AccessLinkRevokeOutcome {
  // REQ-049
  revoked('revoked'),
  notActive('not_active');

  const AccessLinkRevokeOutcome(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static AccessLinkRevokeOutcome fromApi(String value) => values.firstWhere(
    (outcome) => outcome.apiValue == value,
    orElse: () => throw FormatException('Unknown access link revoke outcome', value),
  );

  final String apiValue;
}
