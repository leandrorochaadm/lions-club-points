import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';

void main() {
  group('AttendanceMarkError', () {
    test('should convert activity_not_found from and to its api value', () {
      expect(AttendanceMarkError.fromApi('activity_not_found'), AttendanceMarkError.activityNotFound);
      expect(AttendanceMarkError.activityNotFound.apiValue, 'activity_not_found');
    });

    // REQ-019: the refusal of a day that has not come keeps its value from the server
    test('should convert not_open_yet from and to its api value', () {
      expect(AttendanceMarkError.fromApi('not_open_yet'), AttendanceMarkError.notOpenYet);
      expect(AttendanceMarkError.notOpenYet.apiValue, 'not_open_yet');
    });

    // REQ-020: the refusal after the deadline keeps its value from the server
    test('should convert deadline_passed from and to its api value', () {
      expect(AttendanceMarkError.fromApi('deadline_passed'), AttendanceMarkError.deadlinePassed);
      expect(AttendanceMarkError.deadlinePassed.apiValue, 'deadline_passed');
    });

    // REQ-021: the refusal of a day outside the activity keeps its value from the server
    test('should convert not_activity_day from and to its api value', () {
      expect(AttendanceMarkError.fromApi('not_activity_day'), AttendanceMarkError.notActivityDay);
      expect(AttendanceMarkError.notActivityDay.apiValue, 'not_activity_day');
    });

    // REQ-024: the refusal of a day that already has an attendance keeps its value from the server
    test('should convert already_marked from and to its api value', () {
      expect(AttendanceMarkError.fromApi('already_marked'), AttendanceMarkError.alreadyMarked);
      expect(AttendanceMarkError.alreadyMarked.apiValue, 'already_marked');
    });

    // REQ-025: the refusal of a rejected day keeps its value from the server
    test('should convert rejected from and to its api value', () {
      expect(AttendanceMarkError.fromApi('rejected'), AttendanceMarkError.rejected);
      expect(AttendanceMarkError.rejected.apiValue, 'rejected');
    });

    test('should throw for an unknown value', () {
      expect(() => AttendanceMarkError.fromApi('unknown'), throwsFormatException);
    });
  });
}
