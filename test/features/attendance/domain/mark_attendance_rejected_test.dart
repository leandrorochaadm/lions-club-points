import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/mark_attendance.dart';

import '../../../helpers/member_attendance_fakes.dart';

final _august5th = DateTime(2026, 8, 5);
final _august12th = DateTime(2026, 8, 12);
final _day20 = DateTime(2026, 12, 20);
final _day21 = DateTime(2026, 12, 21);
final _day22 = DateTime(2026, 12, 22);

MemberActivity _meeting({List<Attendance> attendances = const []}) => MemberActivity(
  activity: Activity(
    id: 'a1',
    clubId: '',
    activityTypeId: '',
    typeName: 'Reunião',
    name: 'Reunião de 5 de agosto',
    startDate: _august5th,
    endDate: _august5th,
    points: 10,
  ),
  attendances: attendances,
);

MemberActivity _campaign({List<Attendance> attendances = const []}) => MemberActivity(
  activity: Activity(
    id: 'a2',
    clubId: '',
    activityTypeId: '',
    typeName: 'Campanha',
    name: 'Campanha do agasalho',
    startDate: _day20,
    endDate: _day22,
    points: 10,
  ),
  attendances: attendances,
);

Attendance _attendance(String activityId, DateTime day, AttendanceStatus status) =>
    Attendance(id: 'att-$activityId-${day.day}', activityId: activityId, memberId: 'mem-1', day: day, status: status);

void main() {
  group('MarkAttendance with a rejected attendance', () {
    late FakeMemberAttendanceRepository repository;
    late MarkAttendance markAttendance;

    setUp(() {
      repository = FakeMemberAttendanceRepository();
      markAttendance = MarkAttendance(repository);
    });

    // REQ-025: João's 08/05 attendance was rejected on 08/10, he tries to mark it on 08/12: 0 new attendances,
    // 1 rejection notice
    test('should refuse without calling the repository when the day was rejected', () async {
      final meeting = _meeting(attendances: [_attendance('a1', _august5th, AttendanceStatus.rejected)]);

      final result = await markAttendance(activity: meeting, day: _august5th, today: _august12th);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, AttendanceMarkError.rejected);
      expect(repository.calls, 0);
    });

    // REQ-025: campaign from 12/20 to 12/22 rejected on the 20th, João marks the 21st on 12/21
    test('should mark another day of the activity when only the 20th was rejected', () async {
      final campaign = _campaign(attendances: [_attendance('a2', _day20, AttendanceStatus.rejected)]);

      final result = await markAttendance(activity: campaign, day: _day21, today: _day21);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      expect(repository.marked, [(activityId: 'a2', day: _day21)]);
    });

    // REQ-025: the rejected day stays rejected whatever the time of the mark
    test('should refuse the rejected day whatever the time of the mark', () async {
      final meeting = _meeting(attendances: [_attendance('a1', _august5th, AttendanceStatus.rejected)]);

      final result = await markAttendance(activity: meeting, day: DateTime(2026, 8, 5, 23, 59), today: _august12th);

      expect(result.valueOrNull, AttendanceMarkError.rejected);
      expect(repository.calls, 0);
    });

    // REQ-025: a pending, approved or canceled day is already marked, not rejected
    test('should keep already marked for a pending, approved or canceled day', () async {
      for (final status in [AttendanceStatus.pending, AttendanceStatus.approved, AttendanceStatus.canceled]) {
        final meeting = _meeting(attendances: [_attendance('a1', _august5th, status)]);

        final result = await markAttendance(activity: meeting, day: _august5th, today: _august12th);

        expect(result.valueOrNull, AttendanceMarkError.alreadyMarked, reason: status.name);
      }
      expect(repository.calls, 0);
    });

    // REQ-025: rejected attendance after the deadline: the deadline is answered first
    test('should answer deadline passed before rejected', () async {
      final meeting = _meeting(attendances: [_attendance('a1', _august5th, AttendanceStatus.rejected)]);

      final result = await markAttendance(activity: meeting, day: _august5th, today: DateTime(2026, 10, 20));

      expect(result.valueOrNull, AttendanceMarkError.deadlinePassed);
      expect(repository.calls, 0);
    });
  });
}
