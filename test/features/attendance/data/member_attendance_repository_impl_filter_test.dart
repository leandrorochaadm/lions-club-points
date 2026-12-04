import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/attendance/data/datasources/member_attendance_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/repositories/member_attendance_repository_impl.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements MemberAttendanceRemoteDataSource {}

void main() {
  group('MemberAttendanceRepositoryImpl with a status filter', () {
    late _MockDataSource remote;
    late MemberAttendanceRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = MemberAttendanceRepositoryImpl(remote);
    });

    void answer(Future<List<Attendance>> Function() body) => when(
      () => remote.listMine(limit: 21, offset: 0, status: AttendanceStatus.pending),
    ).thenAnswer((_) => body());

    // REQ-028: João with 2 pending attendances chooses "Pendentes": 2 attendances
    test('should pass the status to the data source', () async {
      final attendances = [
        for (final id in ['att-1', 'att-2'])
          Attendance(
            id: id,
            activityId: 'act-$id',
            memberId: 'mem-1',
            day: DateTime(2026, 8, 5),
            status: AttendanceStatus.pending,
          ),
      ];
      answer(() async => attendances);

      final result = await repository.listMine(limit: 21, offset: 0, status: AttendanceStatus.pending);

      expect(result.valueOrNull, attendances);
      verify(() => remote.listMine(limit: 21, offset: 0, status: AttendanceStatus.pending)).called(1);
    });

    // REQ-028: without connection the filtered read fails instead of looking empty
    test('should return a NetworkFailure when filtering offline', () async {
      answer(() async => throw const NetworkException());

      final result = await repository.listMine(limit: 21, offset: 0, status: AttendanceStatus.pending);

      expect(result.failureOrNull, isA<NetworkFailure>());
    });
  });
}
