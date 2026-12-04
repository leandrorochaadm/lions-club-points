/// Why undoing an attendance was refused.
// REQ-023
enum AttendanceUndoError {
  notPending('not_pending');

  const AttendanceUndoError(this.apiValue);

  /// Throws a [FormatException] for an unknown value.
  static AttendanceUndoError fromApi(String value) => values.firstWhere(
    (error) => error.apiValue == value,
    orElse: () => throw FormatException('Unknown attendance undo error', value),
  );

  final String apiValue;
}
