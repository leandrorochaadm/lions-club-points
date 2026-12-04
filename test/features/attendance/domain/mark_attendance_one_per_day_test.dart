import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/mark_attendance.dart';

import '../../../helpers/member_attendance_fakes.dart';

final _august5th = DateTime(2026, 8, 5);
final _day20 = DateTime(2026, 12, 20);
final _day21 = DateTime(2026, 12, 21);
final _day22 = DateTime(2026, 12, 22);

MemberActivity _meeting({List<Attendance> attendances = const []}) => MemberActivity(
  activity: Activity(
    id: 'act-1',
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
    id: 'act-2',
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
  group('MarkAttendance with one attendance per day', () {
    late FakeMemberAttendanceRepository repository;
    late MarkAttendance markAttendance;

    setUp(() {
      repository = FakeMemberAttendanceRepository();
      markAttendance = MarkAttendance(repository);
    });

    // REQ-024: the board already registered João in the 08/05 meeting, João tries to mark it: 1 attendance, no new one
    test('should refuse without calling the repository when the board already registered the day', () async {
      final meeting = _meeting(attendances: [_attendance('act-1', _august5th, AttendanceStatus.approved)]);

      final result = await markAttendance(activity: meeting, day: _august5th, today: _august5th);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, AttendanceMarkError.alreadyMarked);
      expect(repository.calls, 0);
    });

    // REQ-024: campaign from 12/20 to 12/22, the board registered João on the 20th, João marks the 21st and 22nd:
    // 3 attendances, 1 per day
    test('should mark the other days when the board registered only the 20th', () async {
      final campaign = _campaign(attendances: [_attendance('act-2', _day20, AttendanceStatus.approved)]);

      for (final day in [_day21, _day22]) {
        final result = await markAttendance(activity: campaign, day: day, today: _day22);

        expect(result.isSuccess, isTrue);
        expect(result.valueOrNull, isNull);
      }

      expect(repository.marked, [(activityId: 'act-2', day: _day21), (activityId: 'act-2', day: _day22)]);
    });

    // REQ-024: João already marked 08/05 and it is pending, he tries to mark it again: 1 attendance
    test('should refuse without calling the repository when the day is already pending', () async {
      final meeting = _meeting(attendances: [_attendance('act-1', _august5th, AttendanceStatus.pending)]);

      final result = await markAttendance(activity: meeting, day: _august5th, today: DateTime(2026, 8, 6));

      expect(result.valueOrNull, AttendanceMarkError.alreadyMarked);
      expect(repository.calls, 0);
    });

    // REQ-024: the board registered João on the 20th of the campaign, he tries to mark the 20th: no new attendance
    test('should refuse the day the board registered in a campaign', () async {
      final campaign = _campaign(attendances: [_attendance('act-2', _day20, AttendanceStatus.approved)]);

      final result = await markAttendance(activity: campaign, day: _day20, today: _day22);

      expect(result.valueOrNull, AttendanceMarkError.alreadyMarked);
      expect(repository.calls, 0);
    });

    // REQ-024: a canceled attendance on 08/05 still counts as the attendance of that day
    test('should refuse when the attendance of the day is canceled', () async {
      final meeting = _meeting(attendances: [_attendance('act-1', _august5th, AttendanceStatus.canceled)]);

      final result = await markAttendance(activity: meeting, day: _august5th, today: _august5th);

      expect(result.valueOrNull, AttendanceMarkError.alreadyMarked);
      expect(repository.calls, 0);
    });

    // REQ-024: João already has the 12/21 attendance, a new mark at 23h59 of that day is the same day
    test('should refuse the same day whatever the time of the mark', () async {
      final campaign = _campaign(attendances: [_attendance('act-2', _day21, AttendanceStatus.pending)]);

      final result = await markAttendance(activity: campaign, day: DateTime(2026, 12, 21, 23, 59), today: _day21);

      expect(result.valueOrNull, AttendanceMarkError.alreadyMarked);
      expect(repository.calls, 0);
    });

    // REQ-024: João already has the 08/05 attendance and the deadline has passed: the deadline is answered first
    test('should answer the passed deadline before the existing attendance', () async {
      final meeting = _meeting(attendances: [_attendance('act-1', _august5th, AttendanceStatus.approved)]);

      final result = await markAttendance(activity: meeting, day: _august5th, today: DateTime(2026, 10, 20));

      expect(result.valueOrNull, AttendanceMarkError.deadlinePassed);
      expect(repository.calls, 0);
    });
  });
}
