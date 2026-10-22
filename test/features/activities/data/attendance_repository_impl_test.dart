import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/exceptions.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/activities/data/datasources/activity_remote_data_source.dart';
import 'package:lions_club_points/features/activities/data/models/activity_model.dart';
import 'package:lions_club_points/features/activities/data/repositories/activity_repository_impl.dart';
import 'package:lions_club_points/features/activities/domain/entities/attendance.dart';
import 'package:mocktail/mocktail.dart';

class _MockRemote extends Mock implements ActivityRemoteDataSource {}

void main() {
  late _MockRemote remote;
  late AttendanceRepositoryImpl repository;

  setUp(() {
    remote = _MockRemote();
    repository = AttendanceRepositoryImpl(remote);
  });

  test('attendancesOfYear passes the start year and returns entities', () async {
    when(
      () => remote.attendancesOfYear('c1', 2026),
    ).thenAnswer((_) async => [const AttendanceModel(activityId: 'a1', memberId: 'm1')]);

    final result = await repository.attendancesOfYear('c1', const LionsYear(2026));

    expect(result.valueOrNull, [const Attendance(activityId: 'a1', memberId: 'm1')]);
  });

  test('NetworkException becomes NetworkFailure', () async {
    when(() => remote.attendancesOfYear('c1', 2026)).thenThrow(const NetworkException());

    final result = await repository.attendancesOfYear('c1', const LionsYear(2026));

    expect(result.failureOrNull, isA<NetworkFailure>());
  });
}
