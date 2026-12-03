/// Status of a membership request, with the database spelling.
enum MembershipRequestStatus {
  pending('pending'),
  approved('approved'),
  rejected('rejected');

  const MembershipRequestStatus(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static MembershipRequestStatus fromApi(String value) => values.firstWhere(
    (status) => status.apiValue == value,
    orElse: () => throw FormatException('Unknown membership request status', value),
  );

  final String apiValue;
}
