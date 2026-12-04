import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/find_duplicate_activity.dart';

const _meetingType = 't-ro';
const _campaignType = 't-ca';

Activity _activity({
  String id = 'a1',
  String activityTypeId = _meetingType,
  required DateTime startDate,
  DateTime? endDate,
  DateTime? canceledAt,
}) => Activity(
  id: id,
  clubId: 'c1',
  activityTypeId: activityTypeId,
  typeName: 'Reunião ordinária',
  name: 'Reunião ordinária',
  startDate: startDate,
  endDate: endDate,
  points: 10,
  canceledAt: canceledAt,
);

class _ListActivityRepository implements ActivityRepository {
  _ListActivityRepository([this.activities = const [], this.failure]);

  final List<Activity> activities;
  final Failure? failure;
  final readYears = <LionsYear>[];

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) async {
    readYears.add(year);
    if (failure case final failure?) return Result.failure(failure);
    return Result.success([
      for (final activity in activities)
        if (activity.lionsYear == year) activity,
    ]);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName} is not used');
}

Future<Result<Activity?>> _find(
  _ListActivityRepository repository, {
  String activityTypeId = _meetingType,
  required DateTime startDate,
  DateTime? endDate,
  Activity? original,
}) => FindDuplicateActivity(repository).call(
  clubId: 'c1',
  activityTypeId: activityTypeId,
  startDate: startDate,
  endDate: endDate ?? startDate,
  original: original,
);

void _expectNoDuplicate(Result<Activity?> result) {
  expect(result.isSuccess, isTrue);
  expect(result.valueOrNull, isNull);
}

void main() {
  final august5 = DateTime(2026, 8, 5);

  // REQ-056: a "Campanha" from 20/12 to 22/12 with another "Campanha" already on 21/12 is a duplicate
  test('should find a campaign overlapping another one', () async {
    final existing = _activity(activityTypeId: _campaignType, startDate: DateTime(2026, 12, 21));

    final result = await _find(
      _ListActivityRepository([existing]),
      activityTypeId: _campaignType,
      startDate: DateTime(2026, 12, 20),
      endDate: DateTime(2026, 12, 22),
    );

    expect(result.valueOrNull, existing);
  });

  // REQ-056: moving the "Reunião ordinária" from 04/08 to 05/08, with another one on 05/08, is a duplicate
  test('should find another activity when the date changes', () async {
    final original = _activity(startDate: DateTime(2026, 8, 4));
    final other = _activity(id: 'a2', startDate: august5);

    final result = await _find(_ListActivityRepository([original, other]), startDate: august5, original: original);

    expect(result.valueOrNull, other);
  });

  // REQ-056: a canceled "Reunião ordinária" on 05/08 does not count for a new one on 05/08
  test('should ignore a canceled activity', () async {
    final canceled = _activity(startDate: august5, canceledAt: DateTime(2026, 8, 1));

    _expectNoDuplicate(await _find(_ListActivityRepository([canceled]), startDate: august5));
  });

  // REQ-056: a "Campanha" on 05/08 does not count for a new "Reunião ordinária" on 05/08
  test('should ignore an activity of another type', () async {
    final campaign = _activity(activityTypeId: _campaignType, startDate: august5);

    _expectNoDuplicate(await _find(_ListActivityRepository([campaign]), startDate: august5));
  });

  // REQ-056: editing without changing date or type does not search for duplicates
  test('should not read the repository when editing without date or type change', () async {
    final original = _activity(startDate: august5);
    final repository = _ListActivityRepository([original, _activity(id: 'a2', startDate: august5)]);

    final result = await _find(repository, startDate: DateTime(2026, 8, 5, 21), original: original);

    _expectNoDuplicate(result);
    expect(repository.readYears, isEmpty);
    expect(
      FindDuplicateActivity.needsCheck(
        activityTypeId: _meetingType,
        startDate: DateTime(2026, 8, 5, 21),
        endDate: DateTime(2026, 8, 5, 21),
        original: original,
      ),
      isFalse,
    );
  });

  // REQ-056: editing only the type, to a type already used on that day, searches and finds the duplicate
  test('should check when only the type changes', () async {
    final original = _activity(activityTypeId: _campaignType, startDate: august5);
    final other = _activity(id: 'a2', startDate: august5);

    expect(
      FindDuplicateActivity.needsCheck(
        activityTypeId: _meetingType,
        startDate: august5,
        endDate: august5,
        original: original,
      ),
      isTrue,
    );
    final result = await _find(_ListActivityRepository([original, other]), startDate: august5, original: original);
    expect(result.valueOrNull, other);
  });

  test('should check a new activity and a change of either date', () {
    final original = _activity(startDate: august5, endDate: DateTime(2026, 8, 6));
    bool needsCheck(DateTime startDate, DateTime endDate, Activity? original) => FindDuplicateActivity.needsCheck(
      activityTypeId: _meetingType,
      startDate: startDate,
      endDate: endDate,
      original: original,
    );

    expect(needsCheck(august5, august5, null), isTrue);
    expect(needsCheck(DateTime(2026, 8, 4), DateTime(2026, 8, 6), original), isTrue);
    expect(needsCheck(august5, DateTime(2026, 8, 7), original), isTrue);
  });

  // REQ-056: editing from 05-06/08 to 06-07/08 does not report the edited activity itself
  test('should ignore the activity being edited', () async {
    final original = _activity(startDate: august5, endDate: DateTime(2026, 8, 6));
    final repository = _ListActivityRepository([original]);

    final result = await _find(
      repository,
      startDate: DateTime(2026, 8, 6),
      endDate: DateTime(2026, 8, 7),
      original: original,
    );

    _expectNoDuplicate(result);
    expect(repository.readYears, [const LionsYear(2026)]);
  });

  // REQ-056: an invalid range, from 22/12 to 20/12, does not search for duplicates
  test('should not read the repository for an invalid range', () async {
    final repository = _ListActivityRepository([_activity(startDate: DateTime(2026, 12, 21))]);

    final result = await _find(repository, startDate: DateTime(2026, 12, 22), endDate: DateTime(2026, 12, 20));

    _expectNoDuplicate(result);
    expect(repository.readYears, isEmpty);
  });

  // REQ-056: a range from 28/06 to 02/07 reads both lions years, in order
  test('should read every lions year of the range', () async {
    final repository = _ListActivityRepository();

    final result = await _find(repository, startDate: DateTime(2026, 6, 28), endDate: DateTime(2026, 7, 2));

    _expectNoDuplicate(result);
    expect(repository.readYears, [const LionsYear(2025), const LionsYear(2026)]);
  });

  // REQ-056: without internet the search returns the failure of the first year that cannot be read
  test('should return the failure when a year cannot be read', () async {
    const failure = NetworkFailure();
    final repository = _ListActivityRepository(const [], failure);

    final result = await _find(repository, startDate: DateTime(2026, 6, 28), endDate: DateTime(2026, 7, 2));

    expect(result.failureOrNull, same(failure));
    expect(repository.readYears, [const LionsYear(2025)]);
  });
}
