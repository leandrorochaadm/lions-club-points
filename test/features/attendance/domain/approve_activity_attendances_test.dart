import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/usecases/approve_activity_attendances.dart';

import '../../../helpers/attendance_approval_fakes.dart';

void main() {
  group('ApproveActivityAttendances', () {
    late FakeAttendanceApprovalRepository repository;
    late ApproveActivityAttendances approveActivityAttendances;

    setUp(() {
      repository = FakeAttendanceApprovalRepository();
      approveActivityAttendances = ApproveActivityAttendances(repository);
    });

    // REQ-035: 25 pending of the 05/08 meeting and the board taps "Aprovar todas": all pending of that Activity
    test('should approve all pending attendances of the activity', () async {
      final result = await approveActivityAttendances('act-meeting');

      expect(result.isSuccess, isTrue);
      expect(repository.approvedActivityIds, ['act-meeting']);
      expect(repository.approveCalls, 0);
    });

    // REQ-035: without connection the approval fails instead of looking done
    test('should return the failure of the repository', () async {
      repository.approveAllResult = const Result<void>.failure(NetworkFailure());

      final result = await approveActivityAttendances('act-meeting');

      expect(result.failureOrNull, isA<NetworkFailure>());
    });
  });
}
