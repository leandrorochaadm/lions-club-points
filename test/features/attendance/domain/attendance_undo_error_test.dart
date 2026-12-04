import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_undo_error.dart';

void main() {
  group('AttendanceUndoError', () {
    // REQ-023: the refusal to undo an attendance that is no longer pending keeps its value from the server
    test('should convert not_pending from and to its api value', () {
      expect(AttendanceUndoError.fromApi('not_pending'), AttendanceUndoError.notPending);
      expect(AttendanceUndoError.notPending.apiValue, 'not_pending');
    });

    test('should throw for an unknown value', () {
      expect(() => AttendanceUndoError.fromApi('unknown'), throwsFormatException);
    });
  });
}
