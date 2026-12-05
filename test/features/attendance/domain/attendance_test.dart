import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';

void main() {
  Attendance attendance({
    String id = 'att-1',
    String activityId = 'act-1',
    String memberId = 'mem-1',
    DateTime? day,
    AttendanceStatus status = AttendanceStatus.pending,
  }) =>
      Attendance(id: id, activityId: activityId, memberId: memberId, day: day ?? DateTime(2026, 8, 5), status: status);

  group('Attendance', () {
    test('should be equal when every field is equal', () {
      expect(attendance(), attendance());
      expect(attendance().hashCode, attendance().hashCode);
    });

    test('should differ when any field changes', () {
      final changed = [
        attendance(id: 'att-2'),
        attendance(activityId: 'act-2'),
        attendance(memberId: 'mem-2'),
        attendance(day: DateTime(2026, 8, 6)),
        attendance(status: AttendanceStatus.approved),
      ];

      for (final other in changed) {
        expect(other, isNot(attendance()), reason: '$other');
      }
    });

    test('should differ when the activity name or the points change', () {
      Attendance listed({String? activityName = 'Reunião de 5 de agosto', int? points = 10}) => Attendance(
        id: 'att-1',
        activityId: 'act-1',
        memberId: 'mem-1',
        day: DateTime(2026, 8, 5),
        status: AttendanceStatus.approved,
        activityName: activityName,
        points: points,
      );

      expect(listed(), listed());
      expect(listed().hashCode, listed().hashCode);
      expect(listed(activityName: 'Reunião de 12 de agosto'), isNot(listed()));
      expect(listed(activityName: null), isNot(listed()));
      expect(listed(points: 20), isNot(listed()));
      expect(listed(points: null), isNot(listed()));
    });

    // REQ-083: the instant an attendance was marked is part of its value
    test('should differ when the instant it was marked changes', () {
      Attendance marked(DateTime? createdAt) => Attendance(
        id: 'att-1',
        activityId: 'act-1',
        memberId: 'mem-1',
        day: DateTime(2026, 8, 5),
        status: AttendanceStatus.pending,
        createdAt: createdAt,
      );

      expect(marked(DateTime.utc(2026, 8, 5, 15)), marked(DateTime.utc(2026, 8, 5, 15)));
      expect(marked(DateTime.utc(2026, 8, 5, 15)).hashCode, marked(DateTime.utc(2026, 8, 5, 15)).hashCode);
      expect(marked(DateTime.utc(2026, 8, 6, 15)), isNot(marked(DateTime.utc(2026, 8, 5, 15))));
      expect(marked(null), isNot(marked(DateTime.utc(2026, 8, 5, 15))));
      expect(marked(null).createdAt, isNull);
    });

    // REQ-023: João marked the 12/08 meeting by mistake and may undo it while it is pending
    test('canBeUndone should be true for a pending attendance', () {
      expect(attendance().canBeUndone, isTrue);
    });

    // REQ-023: João's attendance of 12/08 is already approved: 0 "Desfazer" buttons
    test('canBeUndone should be false for approved, rejected and canceled', () {
      for (final status in [AttendanceStatus.approved, AttendanceStatus.rejected, AttendanceStatus.canceled]) {
        expect(attendance(status: status).canBeUndone, isFalse, reason: status.name);
      }
    });
  });
}
