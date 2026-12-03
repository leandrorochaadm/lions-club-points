/// Answer of the database to a submitted membership request.
enum MembershipRequestOutcome {
  submitted('submitted'),
  // REQ-011
  duplicateName('duplicate_name'),
  // REQ-012
  whatsAppInUse('whatsapp_in_use');

  const MembershipRequestOutcome(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static MembershipRequestOutcome fromApi(String value) => values.firstWhere(
    (outcome) => outcome.apiValue == value,
    orElse: () => throw FormatException('Unknown membership request outcome', value),
  );

  final String apiValue;
}
