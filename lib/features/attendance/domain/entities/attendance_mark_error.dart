/// Why an attendance mark was refused.
// REQ-022
enum AttendanceMarkError {
  activityNotFound('activity_not_found');

  const AttendanceMarkError(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static AttendanceMarkError fromApi(String value) => values.firstWhere(
    (error) => error.apiValue == value,
    orElse: () => throw FormatException('Unknown attendance mark error', value),
  );

  final String apiValue;
}
