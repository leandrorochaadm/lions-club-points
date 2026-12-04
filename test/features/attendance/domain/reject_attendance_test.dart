import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/reject_attendance.dart';

import '../../../helpers/attendance_approval_fakes.dart';

Attendance _attendance(AttendanceStatus status) => Attendance(
  id: 'att-joao',
  activityId: 'act-meeting',
  memberId: 'm-joao',
  day: DateTime(2026, 8, 5),
  status: status,
);

void main() {
  group('RejectAttendance', () {
    late FakeAttendanceApprovalRepository repository;
    late RejectAttendance rejectAttendance;

    setUp(() {
      repository = FakeAttendanceApprovalRepository();
      rejectAttendance = RejectAttendance(repository);
    });

    // REQ-036: the board rejects João's attendance of 05/08, worth 10 points: 0 points for it, "recusada" for João
    test('should reject a pending attendance', () async {
      final result = await rejectAttendance(_attendance(AttendanceStatus.pending));

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      expect(repository.rejectedIds, ['att-joao']);
    });

    // REQ-036: only a pending attendance can be rejected
    test('should not call the repository when the attendance is not pending', () async {
      for (final status in [AttendanceStatus.approved, AttendanceStatus.rejected, AttendanceStatus.canceled]) {
        final result = await rejectAttendance(_attendance(status));

        expect(result.valueOrNull, AttendanceApprovalError.notPending, reason: status.name);
      }
      expect(repository.rejectCalls, 0);
    });

    // REQ-036: the attendance was decided while the board was rejecting it
    test('should return the refusal of the repository', () async {
      repository.rejectResult = const Result<AttendanceApprovalError?>.success(AttendanceApprovalError.notPending);

      final result = await rejectAttendance(_attendance(AttendanceStatus.pending));

      expect(result.valueOrNull, AttendanceApprovalError.notPending);
      expect(repository.rejectCalls, 1);
    });

    // REQ-036: without connection the rejection fails instead of looking done
    test('should return the failure of the repository', () async {
      repository.rejectResult = const Result<AttendanceApprovalError?>.failure(NetworkFailure());

      final result = await rejectAttendance(_attendance(AttendanceStatus.pending));

      expect(result.failureOrNull, isA<NetworkFailure>());
    });
  });
}
