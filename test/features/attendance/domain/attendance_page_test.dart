import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_page.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';

void main() {
  Attendance attendance(String id) => Attendance(
    id: id,
    activityId: 'act-1',
    memberId: 'mem-1',
    day: DateTime(2026, 8, 5),
    status: AttendanceStatus.approved,
    activityName: 'Reunião de 5 de agosto',
    points: 10,
  );

  AttendancePage page({String id = 'att-1', bool hasMore = false}) =>
      AttendancePage(items: [attendance(id)], hasMore: hasMore);

  group('AttendancePage', () {
    test('should be equal when every field is equal', () {
      expect(page(), page());
      expect(page().hashCode, page().hashCode);
    });

    test('should differ when the items change', () {
      expect(page(id: 'att-2'), isNot(page()));
    });

    test('should differ when hasMore changes', () {
      expect(page(hasMore: true), isNot(page()));
    });
  });
}
