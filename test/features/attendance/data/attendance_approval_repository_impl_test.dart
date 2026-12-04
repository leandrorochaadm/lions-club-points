import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/attendance/data/datasources/attendance_approval_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/repositories/attendance_approval_repository_impl.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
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
    // REQ-035: the board approves only João's attendance: 1 approved
    test('should return the answer of the data source when approving', () async {
      when(() => remote.approve('att-joao')).thenAnswer((_) async => null);

      final approved = await repository.approve('att-joao');

      expect(approved.isSuccess, isTrue);
      expect(approved.valueOrNull, isNull);

      when(() => remote.approve('att-joao')).thenAnswer((_) async => AttendanceApprovalError.notPending);

      expect((await repository.approve('att-joao')).valueOrNull, AttendanceApprovalError.notPending);
      verify(() => remote.approve('att-joao')).called(2);
    });

    // REQ-035: the board taps "Aprovar todas" on the 05/08 meeting
    test('should approve all through the data source', () async {
      when(() => remote.approveAllOf('act-meeting')).thenAnswer((_) async {});

      expect((await repository.approveAllOf('act-meeting')).isSuccess, isTrue);
      verify(() => remote.approveAllOf('act-meeting')).called(1);
    });

    // REQ-035: without connection the approval fails instead of looking done
    test('should map a network error to a failure', () async {
      when(() => remote.approve('att-joao')).thenAnswer((_) async => throw const NetworkException());
      when(() => remote.approveAllOf('act-meeting')).thenAnswer((_) async => throw const NetworkException());

      expect((await repository.approve('att-joao')).failureOrNull, isA<NetworkFailure>());
      expect((await repository.approveAllOf('act-meeting')).failureOrNull, isA<NetworkFailure>());
    });

    // REQ-035: the server refuses the approval
    test('should return a failure when the server refuses the approval', () async {
      when(() => remote.approve('att-joao')).thenAnswer((_) async => throw const ValidationException());
      when(() => remote.approveAllOf('act-meeting')).thenAnswer((_) async => throw const ValidationException());

      expect((await repository.approve('att-joao')).failureOrNull, isA<ValidationFailure>());
      expect((await repository.approveAllOf('act-meeting')).failureOrNull, isA<ValidationFailure>());
    });

    // REQ-036: the board rejects João's attendance of 05/08, worth 10 points: 0 points for it, "recusada" for João
    test('should return the answer of the data source when rejecting', () async {
      when(() => remote.reject('att-joao')).thenAnswer((_) async => null);

      final rejected = await repository.reject('att-joao');

      expect(rejected.isSuccess, isTrue);
      expect(rejected.valueOrNull, isNull);

      when(() => remote.reject('att-joao')).thenAnswer((_) async => AttendanceApprovalError.notPending);

      expect((await repository.reject('att-joao')).valueOrNull, AttendanceApprovalError.notPending);
      verify(() => remote.reject('att-joao')).called(2);
    });

    // REQ-036: without connection the rejection fails instead of looking done
    test('should map a network error to a failure when rejecting', () async {
      when(() => remote.reject('att-joao')).thenAnswer((_) async => throw const NetworkException());

      expect((await repository.reject('att-joao')).failureOrNull, isA<NetworkFailure>());
    });

    // REQ-036: the server refuses the rejection
    test('should return a failure when the server refuses the rejection', () async {
      when(() => remote.reject('att-joao')).thenAnswer((_) async => throw const ValidationException());

      expect((await repository.reject('att-joao')).failureOrNull, isA<ValidationFailure>());
    });

    // REQ-044: the attendance list of the 05/08 meeting shows "João Silva — pendente"
    test('should return the activity attendances', () async {
      final attendances = [
        Attendance(
          id: 'att-joao',
          activityId: 'act-meeting',
          memberId: 'mem-joao',
          day: DateTime(2026, 8, 5),
          status: AttendanceStatus.pending,
        ),
      ];
      when(() => remote.ofActivity('act-meeting')).thenAnswer((_) async => attendances);

      final result = await repository.ofActivity('act-meeting');

      expect(result.valueOrNull, attendances);
      verify(() => remote.ofActivity('act-meeting')).called(1);
    });

    // REQ-044: without connection the reading of the attendance list is a failure, never an empty list
    test('should return a failure when reading the activity attendances fails', () async {
      when(() => remote.ofActivity('act-meeting')).thenAnswer((_) async => throw const NetworkException());

      final result = await repository.ofActivity('act-meeting');

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(result.valueOrNull, isNull);
    });
  });
}
