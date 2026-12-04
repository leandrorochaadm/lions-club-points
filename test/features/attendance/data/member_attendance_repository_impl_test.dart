import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/attendance/data/datasources/member_attendance_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/data/repositories/member_attendance_repository_impl.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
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
  });
}
