import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';

void main() {
  Activity activity({String id = 'act-1'}) => Activity(
    id: id,
    clubId: '',
    activityTypeId: '',
    typeName: 'Reunião',
    name: 'Reunião de 5 de agosto',
    startDate: DateTime(2026, 8, 5),
    endDate: DateTime(2026, 8, 5),
    points: 10,
  );

  group('MemberActivity', () {
    test('should be equal when the activity is equal', () {
      final first = MemberActivity(activity: activity());
      final second = MemberActivity(activity: activity());

      expect(first, second);
      expect(first.hashCode, second.hashCode);
    });

    test('should differ when the activity changes', () {
      expect(MemberActivity(activity: activity()), isNot(MemberActivity(activity: activity(id: 'act-2'))));
    });

    test('should have no attendances by default', () {
      expect(MemberActivity(activity: activity()).attendances, isEmpty);
    });

    test('should differ when the attendances change', () {
      MemberActivity withStatus(AttendanceStatus status) => MemberActivity(
        activity: activity(),
        attendances: [
          Attendance(id: 'att-1', activityId: 'act-1', memberId: 'mem-1', day: DateTime(2026, 8, 5), status: status),
        ],
      );

      expect(withStatus(AttendanceStatus.pending), withStatus(AttendanceStatus.pending));
      expect(withStatus(AttendanceStatus.pending).hashCode, withStatus(AttendanceStatus.pending).hashCode);
      expect(withStatus(AttendanceStatus.pending), isNot(MemberActivity(activity: activity())));
      expect(withStatus(AttendanceStatus.pending), isNot(withStatus(AttendanceStatus.approved)));
    });

    // REQ-022: the attendance of 05/08 is found even when the time of day differs
    test('should find the attendance of the day ignoring the time', () {
      final attendance = Attendance(
        id: 'att-1',
        activityId: 'act-1',
        memberId: 'mem-1',
        day: DateTime(2026, 8, 5, 8, 30),
        status: AttendanceStatus.pending,
      );
      final item = MemberActivity(activity: activity(), attendances: [attendance]);

      expect(item.attendanceOn(DateTime(2026, 8, 5)), attendance);
      expect(item.attendanceOn(DateTime(2026, 8, 5, 22)), attendance);
    });

    // REQ-022: another day, month or year, or no attendance at all, finds nothing
    test('should return null when there is no attendance on the day', () {
      final item = MemberActivity(
        activity: activity(),
        attendances: [
          Attendance(
            id: 'att-1',
            activityId: 'act-1',
            memberId: 'mem-1',
            day: DateTime(2026, 8, 5),
            status: AttendanceStatus.pending,
          ),
        ],
      );

      expect(item.attendanceOn(DateTime(2026, 8, 6)), isNull);
      expect(item.attendanceOn(DateTime(2026, 9, 5)), isNull);
      expect(item.attendanceOn(DateTime(2027, 8, 5)), isNull);
      expect(MemberActivity(activity: activity()).attendanceOn(DateTime(2026, 8, 5)), isNull);
    });
  });
}
