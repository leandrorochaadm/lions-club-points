import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';

const _lockedMessage = 'Este evento já tem presenças. Para mudar a data, cancele e cadastre de novo.';

Activity _meeting({int attendanceCount = 0, DateTime? startDate, DateTime? endDate}) => Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Reunião ordinária',
  name: 'Reunião de agosto',
  startDate: startDate ?? DateTime(2026, 8, 5),
  endDate: endDate ?? startDate ?? DateTime(2026, 8, 5),
  points: 10,
  attendanceCount: attendanceCount,
);

/// Records every write; reads are not expected.
class _RecordingRepository implements ActivityRepository, ActivityDateRangeWriter {
  int createCalls = 0;
  int updateCalls = 0;
  int updateWithDateRangeCalls = 0;
  int saveAttendanceCalls = 0;
  String? savedName;
  ({DateTime startDate, DateTime endDate})? updatedRange;

  int get writes => createCalls + updateCalls + updateWithDateRangeCalls + saveAttendanceCalls;

  @override
  Future<Result<Activity>> createWithDateRange({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required int points,
    String? note,
    String? globalCauseId,
  }) async {
    createCalls++;
    return Result.success(_meeting(startDate: startDate, endDate: endDate));
  }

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
    updateWithDateRangeCalls++;
    savedName = name;
    updatedRange = (startDate: startDate, endDate: endDate);
    return Result.success(_meeting(startDate: startDate, endDate: endDate));
  }

  @override
  Future<Result<Activity>> update({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) async {
    updateCalls++;
    return Result.success(_meeting(startDate: date));
  }

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async {
    saveAttendanceCalls++;
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName} is not used');
}

ActivityDraft _draft({
  Activity? original,
  required DateTime startDate,
  DateTime? endDate,
  String name = 'Reunião de agosto',
}) => ActivityDraft(
  id: original?.id,
  clubId: 'c1',
  activityTypeId: 't1',
  name: name,
  startDate: startDate,
  endDate: endDate ?? startDate,
  points: 10,
  participantIds: const {'m1'},
  original: original,
);

void _expectLocked(Result<String> result) {
  final failure = (result as Failed<String>).failure as ValidationFailure;
  expect(failure.message, S.activityDatesLocked);
  expect(failure.message, _lockedMessage);
  expect(failure.field, isNull);
}

void main() {
  // REQ-075: meeting of 08/05 with 20 attendances, changing to 08/06: 0 changes, activity with attendance warning
  test('should refuse changing dates when activity has attendance', () async {
    final repository = _RecordingRepository();

    final result = await SaveActivity(repository)(
      _draft(original: _meeting(attendanceCount: 20), startDate: DateTime(2026, 8, 6)),
    );

    _expectLocked(result);
    expect(repository.writes, 0);
  });

  // REQ-075: meeting of 08/05 with 0 attendances, changing to 08/06: 1 activity saved on 08/06
  test('should save new dates when activity has no attendance', () async {
    final repository = _RecordingRepository();

    final result = await SaveActivity(repository)(_draft(original: _meeting(), startDate: DateTime(2026, 8, 6)));

    expect(result, isA<Success<String>>());
    expect(repository.updateWithDateRangeCalls, 1);
    expect(repository.updatedRange, (startDate: DateTime(2026, 8, 6), endDate: DateTime(2026, 8, 6)));
  });

  // REQ-075: with 20 attendances and the same dates (at another time of day), changing only the name is saved
  test('should save other fields when dates are unchanged', () async {
    final repository = _RecordingRepository();
    final original = _meeting(attendanceCount: 20);

    expect(original.isSameDateRange(DateTime(2026, 8, 5, 18), DateTime(2026, 8, 5, 23, 59)), isTrue);

    final result = await SaveActivity(repository)(
      _draft(original: original, startDate: DateTime(2026, 8, 5, 18), name: 'Reunião festiva'),
    );

    expect(result, isA<Success<String>>());
    expect(repository.updateWithDateRangeCalls, 1);
    expect(repository.saveAttendanceCalls, 1);
    expect(repository.savedName, 'Reunião festiva');
  });

  // REQ-075: with attendance, changing only the end date from 08/05 to 08/06 saves nothing
  test('should refuse changing only the end date when activity has attendance', () async {
    final repository = _RecordingRepository();

    final result = await SaveActivity(repository)(
      _draft(original: _meeting(attendanceCount: 20), startDate: DateTime(2026, 8, 5), endDate: DateTime(2026, 8, 6)),
    );

    _expectLocked(result);
    expect(repository.writes, 0);
  });

  // REQ-075: with attendance, changing only the start date of a campaign from 12/20 to 12/22 saves nothing
  test('should refuse changing only the start date when activity has attendance', () async {
    final repository = _RecordingRepository();
    final original = _meeting(attendanceCount: 1, startDate: DateTime(2026, 12, 20), endDate: DateTime(2026, 12, 22));

    final result = await SaveActivity(repository)(
      _draft(original: original, startDate: DateTime(2026, 12, 21), endDate: DateTime(2026, 12, 22)),
    );

    _expectLocked(result);
    expect(repository.writes, 0);
  });

  // REQ-075: with attendance and an end moved before the start, the locked dates are reported first
  test('should report the locked dates before the end before start rule', () async {
    final repository = _RecordingRepository();

    final result = await SaveActivity(repository)(
      _draft(original: _meeting(attendanceCount: 20), startDate: DateTime(2026, 8, 5), endDate: DateTime(2026, 8, 4)),
    );

    _expectLocked(result);
    expect(repository.writes, 0);
  });

  // REQ-075: a new activity has no original, so its dates are not locked
  test('should not lock dates when draft has no original', () async {
    final repository = _RecordingRepository();

    final result = await SaveActivity(repository)(_draft(startDate: DateTime(2026, 8, 6)));

    expect(result, isA<Success<String>>());
    expect(repository.createCalls, 1);
  });

  // REQ-075: the first attendance already locks the dates; with 0 attendances they can change
  test('should lock dates from the first attendance', () {
    expect(_meeting(attendanceCount: 1).canChangeDates, isFalse);
    expect(_meeting().canChangeDates, isTrue);
  });

  // REQ-075: a date range is the same only when both the start day and the end day match
  test('should compare both days of the date range', () {
    final meeting = _meeting();

    expect(meeting.isSameDateRange(DateTime(2026, 8, 5), DateTime(2026, 8, 5)), isTrue);
    expect(meeting.isSameDateRange(DateTime(2026, 8, 4), DateTime(2026, 8, 5)), isFalse);
    expect(meeting.isSameDateRange(DateTime(2026, 8, 5), DateTime(2026, 8, 6)), isFalse);
  });
}
