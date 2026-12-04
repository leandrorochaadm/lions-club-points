import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_undo_error.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/undo_attendance.dart';

import '../../../helpers/member_attendance_fakes.dart';

Attendance _attendance(AttendanceStatus status) =>
    Attendance(id: 'att-a1', activityId: 'a1', memberId: 'mem-1', day: DateTime(2026, 8, 12), status: status);

void main() {
  group('UndoAttendance', () {
    late FakeMemberAttendanceRepository repository;
    late UndoAttendance undoAttendance;

    setUp(() {
      repository = FakeMemberAttendanceRepository();
      undoAttendance = UndoAttendance(repository);
    });

    // REQ-023: João marks the 12/08 meeting by mistake and undoes it: 0 attendances on 12/08
    test('should call the repository with the attendance id when it is pending', () async {
      final result = await undoAttendance(_attendance(AttendanceStatus.pending));

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      expect(repository.undone, ['att-a1']);
    });

    // REQ-023: an attendance that is no longer pending cannot be undone
    test('should return notPending without calling the repository when the attendance is not pending', () async {
      for (final status in [AttendanceStatus.approved, AttendanceStatus.rejected, AttendanceStatus.canceled]) {
        final result = await undoAttendance(_attendance(status));

        expect(result.valueOrNull, AttendanceUndoError.notPending, reason: status.name);
      }
      expect(repository.undoCalls, 0);
    });

    // REQ-023: the board approved the attendance while João was undoing it
    test('should return the refusal of the repository', () async {
      repository.undoResult = const Result<AttendanceUndoError?>.success(AttendanceUndoError.notPending);

      final result = await undoAttendance(_attendance(AttendanceStatus.pending));

      expect(result.valueOrNull, AttendanceUndoError.notPending);
      expect(repository.undoCalls, 1);
    });

    // REQ-023: without connection the undo fails instead of looking done
    test('should return the failure of the repository', () async {
      repository.undoResult = const Result<AttendanceUndoError?>.failure(NetworkFailure());

      final result = await undoAttendance(_attendance(AttendanceStatus.pending));

      expect(result.failureOrNull, isA<NetworkFailure>());
    });
  });
}
