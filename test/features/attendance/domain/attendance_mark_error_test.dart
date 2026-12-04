import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';

void main() {
  group('AttendanceMarkError', () {
    test('should convert activity_not_found from and to its api value', () {
      expect(AttendanceMarkError.fromApi('activity_not_found'), AttendanceMarkError.activityNotFound);
      expect(AttendanceMarkError.activityNotFound.apiValue, 'activity_not_found');
    });

    test('should throw for an unknown value', () {
      expect(() => AttendanceMarkError.fromApi('unknown'), throwsFormatException);
    });
  });
}
