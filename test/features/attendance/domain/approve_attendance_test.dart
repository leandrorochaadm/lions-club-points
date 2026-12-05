import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/approve_attendance.dart';

import '../../../helpers/attendance_approval_fakes.dart';

Attendance _attendance(AttendanceStatus status) => Attendance(
  id: 'att-joao',
  activityId: 'act-meeting',
  memberId: 'm-joao',
  day: DateTime(2026, 8, 5),
  status: status,
);

void main() {
  group('ApproveAttendance', () {
    late FakeAttendanceApprovalRepository repository;
    late ApproveAttendance approveAttendance;

    setUp(() {
      repository = FakeAttendanceApprovalRepository();
      approveAttendance = ApproveAttendance(repository);
    });

    // REQ-035: the board approves only João's attendance: 1 approved
    test('should call the repository with the attendance id when it is pending', () async {
      final result = await approveAttendance(_attendance(AttendanceStatus.pending));

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      expect(repository.approvedIds, ['att-joao']);
    });

    // REQ-046: João appears in the photo of 05/08 and the board changes from "recusada" to "aprovada": 1 approved
    // attendance, 10 points in the ranking
    test('should call the repository when the attendance is rejected', () async {
      final result = await approveAttendance(_attendance(AttendanceStatus.rejected));

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      expect(repository.approvedIds, ['att-joao']);
    });

    // REQ-035, REQ-046: only a pending or rejected attendance can be approved
    test('should not call the repository when the attendance is not pending', () async {
      for (final status in [AttendanceStatus.approved, AttendanceStatus.canceled]) {
        final result = await approveAttendance(_attendance(status));

        expect(result.valueOrNull, AttendanceApprovalError.notPending, reason: status.name);
      }
      expect(repository.approveCalls, 0);
    });

    // REQ-035: the attendance was decided while the board was approving it
    test('should return the refusal of the repository', () async {
      repository.approveResult = const Result<AttendanceApprovalError?>.success(AttendanceApprovalError.notPending);

      final result = await approveAttendance(_attendance(AttendanceStatus.pending));

      expect(result.valueOrNull, AttendanceApprovalError.notPending);
      expect(repository.approveCalls, 1);
    });

    // REQ-035: without connection the approval fails instead of looking done
    test('should return the failure of the repository', () async {
      repository.approveResult = const Result<AttendanceApprovalError?>.failure(NetworkFailure());

      final result = await approveAttendance(_attendance(AttendanceStatus.pending));

      expect(result.failureOrNull, isA<NetworkFailure>());
    });
  });
}
