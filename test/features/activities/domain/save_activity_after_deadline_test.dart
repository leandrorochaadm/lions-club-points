import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';

final _meetingDay = DateTime(2026, 8, 5);
final _today = DateTime(2026, 10, 20);

Activity _meeting({int attendanceCount = 0}) => Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Reunião ordinária',
  name: 'Reunião de 5 de agosto',
  startDate: _meetingDay,
  endDate: _meetingDay,
  points: 10,
  attendanceCount: attendanceCount,
);

/// Records the writes of an existing activity; reads are not expected.
class _RecordingRepository implements ActivityRepository, ActivityDateRangeWriter {
  _RecordingRepository({this.attendanceResult = const Result<void>.success(null)});

  final Result<void> attendanceResult;
  final List<String> updatedIds = [];
  final List<({String activityId, Set<String> presentMemberIds})> attendanceCalls = [];

  @override
  Future<Result<Activity>> updateWithDateRange({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required int points,
    String? note,
    String? globalCauseId,
  }) async {
    updatedIds.add(id);
    return Result.success(_meeting());
  }

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async {
    attendanceCalls.add((activityId: activityId, presentMemberIds: presentMemberIds));
    return attendanceResult;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName} is not used');
}

ActivityDraft _draft({required Activity original, required Set<String> participantIds}) => ActivityDraft(
  id: original.id,
  clubId: original.clubId,
  activityTypeId: original.activityTypeId,
  name: original.name,
  startDate: original.startDate,
  endDate: original.endDate,
  points: original.points,
  participantIds: participantIds,
  original: original,
);

void main() {
  // REQ-043: on 10/20 (76 days later), João says he was at the 08/05 meeting and the board registers it: 1 approved
  // attendance
  test('should save board attendance when member deadline has passed', () async {
    final meeting = _meeting();
    expect(meeting.isSelfCheckInDeadlinePassedOn(_today), isTrue);
    final repository = _RecordingRepository();

    final result = await SaveActivity(repository)(_draft(original: meeting, participantIds: const {'joao'}));

    expect((result as Success<String>).value, 'a1');
    expect(repository.attendanceCalls, hasLength(1));
    expect(repository.attendanceCalls.single.activityId, 'a1');
    expect(repository.attendanceCalls.single.presentMemberIds, {'joao'});
  });

  // REQ-043: after the deadline, the board adds João to a meeting that already has attendance, keeping its dates
  test('should add attendee after deadline when activity already has attendance', () async {
    final meeting = _meeting(attendanceCount: 1);
    expect(meeting.isSelfCheckInDeadlinePassedOn(_today), isTrue);
    final repository = _RecordingRepository();

    final result = await SaveActivity(repository)(
      _draft(original: meeting, participantIds: const {'antonio', 'joao'}),
    );

    expect((result as Success<String>).value, 'a1');
    expect(repository.attendanceCalls, hasLength(1));
    expect(repository.attendanceCalls.single.presentMemberIds, {'antonio', 'joao'});
  });

  // REQ-043: saving the late attendance fails without internet: the repository failure is returned, the activity is
  // already saved
  test('should return failure when saving late attendance fails', () async {
    final meeting = _meeting();
    expect(meeting.isSelfCheckInDeadlinePassedOn(_today), isTrue);
    final repository = _RecordingRepository(attendanceResult: const Result<void>.failure(NetworkFailure()));

    final result = await SaveActivity(repository)(_draft(original: meeting, participantIds: const {'joao'}));

    expect((result as Failed<String>).failure, isA<NetworkFailure>());
    expect(repository.updatedIds, ['a1']);
    expect(repository.attendanceCalls, hasLength(1));
  });
}
