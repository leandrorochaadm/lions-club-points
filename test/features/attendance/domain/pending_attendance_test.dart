import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';

import '../../../helpers/pending_attendance_fixtures.dart';

void main() {
  group('PendingAttendance', () {
    final base = pendingAttendanceOf('p1', activity: meeting, member: memberNamed('joao', 'João'));

    PendingAttendance copy({PendingAttendance? attendanceFrom, String? firstName, bool otherActivity = false}) =>
        PendingAttendance(
          attendance: (attendanceFrom ?? base).attendance,
          member: memberNamed('joao', firstName ?? 'João'),
          activity: otherActivity ? campaign : meeting,
        );

    // REQ-034: a pending attendance carries the member and the activity
    test('should be equal when every field is the same', () {
      expect(copy(), base);
      expect(copy().hashCode, base.hashCode);
    });

    // REQ-034: a different attendance, member or activity is another pending attendance
    test('should differ when any field differs', () {
      expect(copy(attendanceFrom: pendingAttendanceOf('p2', activity: meeting)), isNot(base));
      expect(copy(firstName: 'Pedro'), isNot(base));
      expect(copy(otherActivity: true), isNot(base));
    });
  });
}
