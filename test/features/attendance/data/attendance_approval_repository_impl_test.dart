import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/attendance/data/datasources/attendance_approval_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/repositories/attendance_approval_repository_impl.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/pending_attendance_fixtures.dart';

class _MockDataSource extends Mock implements AttendanceApprovalRemoteDataSource {}

void main() {
  group('AttendanceApprovalRepositoryImpl', () {
    late _MockDataSource remote;
    late AttendanceApprovalRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = AttendanceApprovalRepositoryImpl(remote);
    });

    void answer(Future<List<PendingAttendance>> Function() body) =>
        when(() => remote.pending()).thenAnswer((_) => body());

    // REQ-034: the board sees the pending attendances of the club
    test('should return the pending attendances on success', () async {
      final pending = pendingAttendancesOf(meeting, 2);
      answer(() async => pending);

      final result = await repository.pending();

      expect(result.valueOrNull, pending);
      verify(() => remote.pending()).called(1);
    });

    // REQ-034: no connection, a server error or an expired session is a failure, never an empty list
    test('should return failure when the data source throws', () async {
      answer(() async => throw const NetworkException());
      final offline = await repository.pending();
      expect(offline.failureOrNull, isA<NetworkFailure>());
      expect(offline.valueOrNull, isNull);

      answer(() async => throw const UnexpectedException());
      expect((await repository.pending()).failureOrNull, isA<UnexpectedFailure>());

      answer(() async => throw const PermissionDeniedException());
      expect((await repository.pending()).failureOrNull, isA<PermissionDenied>());
    });
  });
}
