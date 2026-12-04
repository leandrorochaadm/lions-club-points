/// Why an attendance mark was refused.
// REQ-022
enum AttendanceMarkError {
  activityNotFound('activity_not_found'),

  // REQ-019
  notOpenYet('not_open_yet'),

  // REQ-020
  deadlinePassed('deadline_passed'),

  // REQ-021
  notActivityDay('not_activity_day'),

  // REQ-024
  alreadyMarked('already_marked'),

  // REQ-025
  rejected('rejected');

  const AttendanceMarkError(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static AttendanceMarkError fromApi(String value) => values.firstWhere(
    (error) => error.apiValue == value,
    orElse: () => throw FormatException('Unknown attendance mark error', value),
  );

  final String apiValue;
}
