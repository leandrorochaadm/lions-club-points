import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/attendance/data/datasources/member_attendance_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/repositories/member_attendance_repository_impl.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_undo_error.dart';
import 'package:mocktail/mocktail.dart';

class _MockDataSource extends Mock implements MemberAttendanceRemoteDataSource {}

void main() {
  group('MemberAttendanceRepositoryImpl', () {
    final day = DateTime(2026, 8, 5);

    late _MockDataSource remote;
    late MemberAttendanceRepositoryImpl repository;

    setUp(() {
      remote = _MockDataSource();
      repository = MemberAttendanceRepositoryImpl(remote);
    });

    void answer(Future<AttendanceMarkError?> Function() body) =>
        when(() => remote.mark(activityId: 'act-1', day: day)).thenAnswer((_) => body());

    // REQ-022: João marks the meeting of 08/05 worth 10 points: 1 pending attendance, 0 points in the ranking
    test('should return no error when the data source saves the attendance', () async {
      answer(() async => null);

      final result = await repository.mark(activityId: 'act-1', day: day);

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      verify(() => remote.mark(activityId: 'act-1', day: day)).called(1);
    });

    // REQ-022: an activity outside the member's club is refused
    test('should return the refusal of the data source', () async {
      answer(() async => AttendanceMarkError.activityNotFound);

      final result = await repository.mark(activityId: 'act-1', day: day);

      expect(result.valueOrNull, AttendanceMarkError.activityNotFound);
    });

    // REQ-022: without connection the mark fails instead of looking saved
    test('should return a failure when the data source throws', () async {
      answer(() async => throw const NetworkException());

      final result = await repository.mark(activityId: 'act-1', day: day);

      expect(result.failureOrNull, isA<NetworkFailure>());
    });

    void answerUndo(Future<AttendanceUndoError?> Function() body) =>
        when(() => remote.undo('att-a1')).thenAnswer((_) => body());

    // REQ-023: João marks the 12/08 meeting by mistake and undoes it: 0 attendances on 12/08
    test('undo should return no error when the data source deletes the attendance', () async {
      answerUndo(() async => null);

      final result = await repository.undo('att-a1');

      expect(result.isSuccess, isTrue);
      expect(result.valueOrNull, isNull);
      verify(() => remote.undo('att-a1')).called(1);
    });

    // REQ-023: an attendance that is no longer pending is refused
    test('undo should return the refusal of the data source', () async {
      answerUndo(() async => AttendanceUndoError.notPending);

      final result = await repository.undo('att-a1');

      expect(result.valueOrNull, AttendanceUndoError.notPending);
    });

    // REQ-023: without connection the undo fails instead of looking done
    test('undo should return a failure when the data source throws', () async {
      answerUndo(() async => throw const NetworkException());

      final result = await repository.undo('att-a1');

      expect(result.failureOrNull, isA<NetworkFailure>());
    });

    void answerList(Future<List<Attendance>> Function() body) =>
        when(() => remote.listMine(limit: 21, offset: 20)).thenAnswer((_) => body());

    // REQ-027: João's attendances are read page by page
    test('listMine should return the attendances of the data source', () async {
      final attendance = Attendance(
        id: 'att-1',
        activityId: 'act-1',
        memberId: 'mem-1',
        day: DateTime(2026, 8, 5),
        status: AttendanceStatus.approved,
        activityName: 'Reunião de 5 de agosto',
        points: 10,
      );
      answerList(() async => [attendance]);

      final result = await repository.listMine(limit: 21, offset: 20);

      expect(result.valueOrNull, [attendance]);
      verify(() => remote.listMine(limit: 21, offset: 20)).called(1);
    });

    // REQ-027: without connection the read fails instead of looking empty
    test('listMine should return a NetworkFailure when offline', () async {
      answerList(() async => throw const NetworkException());

      final result = await repository.listMine(limit: 21, offset: 20);

      expect(result.failureOrNull, isA<NetworkFailure>());
    });

    // REQ-027: a server error is a failure, never an empty list
    test('listMine should return an UnexpectedFailure on a server error', () async {
      answerList(() async => throw const UnexpectedException());

      final result = await repository.listMine(limit: 21, offset: 20);

      expect(result.failureOrNull, isA<UnexpectedFailure>());
    });
  });
}
