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
  });
}
