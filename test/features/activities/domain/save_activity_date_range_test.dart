import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';

class _RangeRepository implements ActivityRepository, ActivityDateRangeWriter {
  _RangeRepository({this.createFailure});

  final Failure? createFailure;

  final List<String> calls = [];
  ({DateTime startDate, DateTime endDate})? createdRange;
  ({String id, DateTime startDate, DateTime endDate})? updatedRange;
  Activity? saved;
  String? attendanceActivityId;

  Activity _activity({
    required String id,
    required String activityTypeId,
    required String name,
    required DateTime startDate,
    required DateTime endDate,
    required int points,
  }) => Activity(
    id: id,
    clubId: 'c1',
    activityTypeId: activityTypeId,
    typeName: 'Tipo',
    name: name,
    startDate: startDate,
    endDate: endDate,
    points: points,
  );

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
    calls.add('createWithDateRange');
    createdRange = (startDate: startDate, endDate: endDate);
    if (createFailure case final failure?) return Result.failure(failure);
    final activity = _activity(
      id: 'created',
      activityTypeId: activityTypeId,
      name: name,
      startDate: startDate,
      endDate: endDate,
      points: points,
    );
    saved = activity;
    return Result.success(activity);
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
    calls.add('updateWithDateRange');
    updatedRange = (id: id, startDate: startDate, endDate: endDate);
    final activity = _activity(
      id: id,
      activityTypeId: activityTypeId,
      name: name,
      startDate: startDate,
      endDate: endDate,
      points: points,
    );
    saved = activity;
    return Result.success(activity);
  }

  @override
  Future<Result<Activity>> create({
    required String clubId,
    required String activityTypeId,
    required String name,
    required DateTime date,
    required int points,
    String? note,
    String? globalCauseId,
  }) async {
    calls.add('create');
    return Result.success(
      _activity(
        id: 'created',
        activityTypeId: activityTypeId,
        name: name,
        startDate: date,
        endDate: date,
        points: points,
      ),
    );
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
    calls.add('update');
    return Result.success(
      _activity(id: id, activityTypeId: activityTypeId, name: name, startDate: date, endDate: date, points: points),
    );
  }

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async {
    calls.add('attendance');
    attendanceActivityId = activityId;
    return const Result<void>.success(null);
  }

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) async => throw UnimplementedError();

  @override
  Future<Result<Activity>> byId(String id) async => throw UnimplementedError();

  @override
  Future<Result<void>> cancel(String id) async => throw UnimplementedError();

  @override
  Future<Result<Set<String>>> attendanceOf(String activityId) async => throw UnimplementedError();
}

ActivityDraft _draft({String? id, required DateTime startDate, required DateTime endDate, int points = 10}) =>
    ActivityDraft(
      id: id,
      clubId: 'c1',
      activityTypeId: 't1',
      name: 'Campanha do agasalho',
      startDate: startDate,
      endDate: endDate,
      points: points,
      participantIds: const {'m1'},
    );

void main() {
  // REQ-051: a campaign from 12/20 to 12/22 is saved as one activity with 3 days
  test('should save one activity with 3 days when the campaign runs from 12/20 to 12/22', () async {
    final repository = _RangeRepository();

    final result = await SaveActivity(repository)(
      _draft(startDate: DateTime(2026, 12, 20), endDate: DateTime(2026, 12, 22)),
    );

    expect(result, isA<Success<String>>());
    expect(repository.calls, ['createWithDateRange', 'attendance']);
    expect(repository.createdRange, (startDate: DateTime(2026, 12, 20), endDate: DateTime(2026, 12, 22)));
    expect(repository.saved!.days.length, 3);
    expect(repository.attendanceActivityId, 'created');
  });

  // REQ-051: a meeting with start and end on 08/05 is saved as a single-day activity
  test('should save one activity when start and end are 08/05', () async {
    final repository = _RangeRepository();

    final result = await SaveActivity(repository)(
      _draft(startDate: DateTime(2026, 8, 5), endDate: DateTime(2026, 8, 5)),
    );

    expect(result, isA<Success<String>>());
    expect(repository.calls, ['createWithDateRange', 'attendance']);
    expect(repository.createdRange, (startDate: DateTime(2026, 8, 5), endDate: DateTime(2026, 8, 5)));
    expect(repository.saved!.days.length, 1);
  });

  // REQ-051: start on 12/22 and end on 12/20 saves no activity
  test('should fail on the end date field without calling the repository when the end is before the start', () async {
    final repository = _RangeRepository();

    final result = await SaveActivity(repository)(
      _draft(startDate: DateTime(2026, 12, 22), endDate: DateTime(2026, 12, 20)),
    );

    final failure = (result as Failed<String>).failure as ValidationFailure;
    expect(failure.message, S.activityEndBeforeStart);
    expect(failure.message, 'A data de fim não pode ser antes da data de início.');
    expect(failure.field, ActivityDraft.endDateField);
    expect(ActivityDraft.endDateField, 'endDate');
    expect(repository.calls, isEmpty);
  });

  // REQ-051: on the same day, an end time earlier than the start time is still one valid day
  test('should accept the same day regardless of the time', () async {
    final repository = _RangeRepository();

    final result = await SaveActivity(repository)(
      _draft(startDate: DateTime(2026, 8, 5, 18), endDate: DateTime(2026, 8, 5, 8)),
    );

    expect(result, isA<Success<String>>());
    expect(repository.calls, ['createWithDateRange', 'attendance']);
    expect(repository.saved!.days.length, 1);
  });

  // REQ-051: an end date one day after the start is accepted
  test('should accept an end date one day after the start', () async {
    final repository = _RangeRepository();

    final result = await SaveActivity(repository)(
      _draft(startDate: DateTime(2026, 8, 5), endDate: DateTime(2026, 8, 6)),
    );

    expect(result, isA<Success<String>>());
    expect(repository.createdRange, (startDate: DateTime(2026, 8, 5), endDate: DateTime(2026, 8, 6)));
  });

  // REQ-051: changing an activity to run from 12/20 to 12/22 saves both dates
  test('should update with both dates when the draft has an id', () async {
    final repository = _RangeRepository();

    final result = await SaveActivity(repository)(
      _draft(id: 'a1', startDate: DateTime(2026, 12, 20), endDate: DateTime(2026, 12, 22)),
    );

    expect(result, isA<Success<String>>());
    expect(repository.calls, ['updateWithDateRange', 'attendance']);
    expect(repository.updatedRange, (id: 'a1', startDate: DateTime(2026, 12, 20), endDate: DateTime(2026, 12, 22)));
  });

  // REQ-051: changing an activity so that the end is before the start saves nothing
  test('should not update when the end is before the start', () async {
    final repository = _RangeRepository();

    final result = await SaveActivity(repository)(
      _draft(id: 'a1', startDate: DateTime(2026, 12, 22), endDate: DateTime(2026, 12, 20)),
    );

    final failure = (result as Failed<String>).failure as ValidationFailure;
    expect(failure.message, S.activityEndBeforeStart);
    expect(failure.field, ActivityDraft.endDateField);
    expect(repository.calls, isEmpty);
  });

  // REQ-051: with zero points and an end before the start, the points are reported first
  test('should report the points first when both rules fail', () async {
    final repository = _RangeRepository();

    final result = await SaveActivity(repository)(
      _draft(startDate: DateTime(2026, 12, 22), endDate: DateTime(2026, 12, 20), points: 0),
    );

    final failure = (result as Failed<String>).failure as ValidationFailure;
    expect(failure.message, S.pointsMustBePositive);
    expect(failure.field, 'points');
    expect(repository.calls, isEmpty);
  });

  // REQ-051: a draft with only the legacy date lasts a single day
  test('should use date as start and end when only date is given', () {
    final draft = ActivityDraft(
      clubId: 'c1',
      activityTypeId: 't1',
      name: 'Reunião',
      date: DateTime(2026, 8, 5),
      points: 10,
      participantIds: const {},
    );

    expect(draft.startDate, DateTime(2026, 8, 5));
    expect(draft.endDate, DateTime(2026, 8, 5));
    expect(draft.date, draft.startDate);
  });

  // REQ-051: a draft without a start date cannot be built
  test('should throw when no start date is given', () {
    expect(
      () => ActivityDraft(
        clubId: 'c1',
        activityTypeId: 't1',
        name: 'Reunião',
        points: 10,
        participantIds: const {},
      ),
      throwsArgumentError,
    );
  });

  // REQ-051: when saving the date range fails, no attendance is saved
  test('should return the writer failure without saving attendance', () async {
    final repository = _RangeRepository(createFailure: const YearClosed('2026-2027'));

    final result = await SaveActivity(repository)(
      _draft(startDate: DateTime(2026, 12, 20), endDate: DateTime(2026, 12, 22)),
    );

    final failure = (result as Failed<String>).failure;
    expect(failure, isA<YearClosed>());
    expect((failure as YearClosed).year, '2026-2027');
    expect(repository.calls, ['createWithDateRange']);
  });
}
