/// Status of an attendance.
// REQ-022
enum AttendanceStatus {
  pending('pending'),
  approved('approved'),
  rejected('rejected'),
  canceled('canceled');

  const AttendanceStatus(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static AttendanceStatus fromApi(String value) => values.firstWhere(
    (status) => status.apiValue == value,
    orElse: () => throw FormatException('Unknown attendance status', value),
  );

  final String apiValue;

  // REQ-022
  bool get countsPoints => switch (this) {
    approved => true,
    pending || rejected || canceled => false,
  };

  bool get canBeApproved => switch (this) {
    // REQ-035
    pending => true,
    // REQ-046
    rejected => true,
    approved || canceled => false,
  };

  // REQ-036
  bool get canBeRejected => switch (this) {
    pending => true,
    approved || rejected || canceled => false,
  };
}
