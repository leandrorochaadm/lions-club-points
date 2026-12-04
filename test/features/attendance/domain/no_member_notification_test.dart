import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/approve_activity_attendances.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/approve_attendance.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/reject_attendance.dart';

import '../../../helpers/attendance_approval_fakes.dart';

Attendance _attendance({String id = 'att-joao', DateTime? day}) => Attendance(
  id: id,
  activityId: 'act-meeting',
  memberId: 'm-joao',
  day: day ?? DateTime(2026, 8, 5),
  status: AttendanceStatus.pending,
);

void main() {
  group('Attendance decisions without member notification', () {
    // The use cases take the approval repository only: there is no notifier to inject.
    late FakeAttendanceApprovalRepository repository;

    setUp(() => repository = FakeAttendanceApprovalRepository());

    // REQ-032: the board rejects João's attendance of 05/08: 0 notices to João
    test('should only reject when the board rejects an attendance', () async {
      final result = await RejectAttendance(repository)(_attendance());

      expect(result.isSuccess, isTrue);
      expect(repository.rejectCalls, 1);
      expect(repository.rejectedIds, ['att-joao']);
      expect(repository.approveCalls, 0);
      expect(repository.approveAllCalls, 0);
      expect(repository.pendingCalls, 0);
    });

    // REQ-032: the board approves João's attendance of 12/08: 0 notices to João
    test('should only approve when the board approves an attendance', () async {
      final result = await ApproveAttendance(repository)(_attendance(id: 'att-joao-12', day: DateTime(2026, 8, 12)));

      expect(result.isSuccess, isTrue);
      expect(repository.approveCalls, 1);
      expect(repository.approvedIds, ['att-joao-12']);
      expect(repository.rejectCalls, 0);
      expect(repository.approveAllCalls, 0);
      expect(repository.pendingCalls, 0);
    });

    // REQ-032: the board approves all the attendances of an activity: 0 notices to the members
    test('should only approve all when the board approves all of an activity', () async {
      final result = await ApproveActivityAttendances(repository)('act-meeting');

      expect(result.isSuccess, isTrue);
      expect(repository.approveAllCalls, 1);
      expect(repository.approvedActivityIds, ['act-meeting']);
      expect(repository.approveCalls, 0);
      expect(repository.rejectCalls, 0);
      expect(repository.pendingCalls, 0);
    });
  });
}
