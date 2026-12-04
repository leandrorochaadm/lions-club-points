/// Answer of the database to the deletion of the own access.
enum MemberAccessDeletionOutcome {
  // REQ-033
  deleted('deleted'),
  noAccess('no_access');

  const MemberAccessDeletionOutcome(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static MemberAccessDeletionOutcome fromApi(String value) => values.firstWhere(
    (outcome) => outcome.apiValue == value,
    orElse: () => throw FormatException('Unknown member access deletion outcome', value),
  );

  final String apiValue;
}
