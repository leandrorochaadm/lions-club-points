import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_undo_error.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_undo_error_label.dart';

void main() {
  // REQ-023: a refused undo tells the member that the attendance can no longer be undone
  test('should explain that the attendance can no longer be undone', () {
    expect(AttendanceUndoError.notPending.label, S.attendanceNotPending);
    expect(
      AttendanceUndoError.notPending.label,
      'Esta presença não pode mais ser desfeita. A lista foi atualizada.',
    );
  });
}
