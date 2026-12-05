import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/board_attendance_launch.dart';

const _joao = 'm-joao';
const _maria = 'm-maria';

/// An attendance at the meeting of 05/08.
Attendance _attendance(String memberId, AttendanceStatus status) => Attendance(
  id: 'att-$memberId',
  activityId: 'a1',
  memberId: memberId,
  day: DateTime(2026, 8, 5),
  status: status,
);

void main() {
  group('BoardAttendanceLaunch', () {
    // REQ-045: João with a pending attendance on 05/08, the board tries to register: 1 attendance of João on 05/08
    test('should not launch a new attendance for a member with a pending one', () {
      final joao = _attendance(_joao, AttendanceStatus.pending);

      final ids = BoardAttendanceLaunch.newAttendanceIds(
        presentMemberIds: {_joao, _maria},
        withAttendanceIds: {joao.memberId},
      );

      expect(ids, {_maria});
    });

    // REQ-045: João with an approved attendance on 05/08, the board tries to register: 1 attendance of João on 05/08
    test('should not launch a new attendance for a member with an approved one', () {
      final joao = _attendance(_joao, AttendanceStatus.approved);

      final ids = BoardAttendanceLaunch.newAttendanceIds(
        presentMemberIds: {_joao, _maria},
        withAttendanceIds: {joao.memberId},
      );

      expect(ids, {_maria});
    });

    // REQ-045: every present member already has an attendance on the day: nothing new is registered
    test('should launch nothing when every present member already has an attendance', () {
      final ids = BoardAttendanceLaunch.newAttendanceIds(
        presentMemberIds: {_joao, _maria},
        withAttendanceIds: {_joao, _maria},
      );

      expect(ids, isEmpty);
    });

    // REQ-045: "mark all" with João pending and Maria without attendance: only Maria is marked
    test('should mark all but the pending members', () {
      final ids = BoardAttendanceLaunch.markAllIds(
        memberIds: [_joao, _maria],
        dayAttendances: [_attendance(_joao, AttendanceStatus.pending)],
      );

      expect(ids, {_maria});
    });

    // REQ-045: João with an approved attendance on 05/08 stays marked by "mark all": 1 attendance of João on 05/08
    test('should keep the approved members when marking all', () {
      final joao = _attendance(_joao, AttendanceStatus.approved);

      final marked = BoardAttendanceLaunch.markAllIds(memberIds: [_joao, _maria], dayAttendances: [joao]);

      expect(marked, {_joao, _maria});
      expect(
        BoardAttendanceLaunch.newAttendanceIds(presentMemberIds: marked, withAttendanceIds: {joao.memberId}),
        {_maria},
      );
    });

    // REQ-045: a rejected or canceled attendance on the day stays out of "mark all"
    test('should leave rejected and canceled members out of mark all', () {
      final ids = BoardAttendanceLaunch.markAllIds(
        memberIds: [_joao, 'm-ana', _maria],
        dayAttendances: [
          _attendance(_joao, AttendanceStatus.rejected),
          _attendance('m-ana', AttendanceStatus.canceled),
        ],
      );

      expect(ids, {_maria});
    });

    // REQ-045: no attendance read for the day (new activity or failed reading): "mark all" marks every member
    test('should mark every member when there is no attendance on the day', () {
      final ids = BoardAttendanceLaunch.markAllIds(memberIds: [_joao, _maria], dayAttendances: const []);

      expect(ids, {_joao, _maria});
    });

    // REQ-045: only a member without attendance or with an approved one on the day keeps the checkbox
    test('should keep the checkbox only without attendance or with an approved one', () {
      expect(BoardAttendanceLaunch.keepsCheckbox(null), isTrue);
      for (final status in AttendanceStatus.values) {
        expect(
          BoardAttendanceLaunch.keepsCheckbox(_attendance(_joao, status)),
          status == AttendanceStatus.approved,
          reason: '$status',
        );
      }
    });
  });
}
