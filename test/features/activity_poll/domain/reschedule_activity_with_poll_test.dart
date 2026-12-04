import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_save_outcome.dart';
import 'package:lions_club_points/features/activity_poll/domain/usecases/reschedule_activity_with_poll.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

import '../../../helpers/activity_poll_fakes.dart';

final _dinnerDate = DateTime(2026, 12, 20);
final _newDate = DateTime(2026, 12, 27);
final _newDeadline = DateTime(2026, 12, 26, 18);

Activity _dinner({int attendanceCount = 0}) => Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Jantar',
  name: 'Jantar de Natal',
  startDate: _dinnerDate,
  endDate: _dinnerDate,
  points: 10,
  attendanceCount: attendanceCount,
);

ActivityDraft _draft({Activity? original, DateTime? startDate, DateTime? endDate, String name = 'Jantar de Natal'}) =>
    ActivityDraft(
      id: original?.id,
      clubId: 'c1',
      activityTypeId: 't1',
      name: name,
      startDate: startDate ?? _dinnerDate,
      endDate: endDate ?? startDate ?? _dinnerDate,
      points: 10,
      participantIds: const {},
      original: original,
    );

ActivityDraft _moved({Activity? original}) => _draft(original: original ?? _dinner(), startDate: _newDate);

/// Counts the activity writes; every method not used here throws.
class _RecordingActivityRepository implements ActivityRepository, ActivityDateRangeWriter {
  int updateWithDateRangeCalls = 0;
  String? lastUpdatedId;
  ({DateTime startDate, DateTime endDate})? lastRange;

  /// Null answers the update with a success.
  Result<Activity>? updateResult;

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
    lastUpdatedId = id;
    lastRange = (startDate: startDate, endDate: endDate);
    return updateResult ?? Result<Activity>.success(_dinner());
  }

  @override
  Future<Result<void>> saveAttendance({
    required String clubId,
    required String activityId,
    required Set<String> presentMemberIds,
  }) async => const Result<void>.success(null);

  @override
  Future<Result<List<Activity>>> listByYear(String clubId, LionsYear year) async =>
      const Result<List<Activity>>.success([]);

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName} is not used');
}

void main() {
  late _RecordingActivityRepository activities;
  late FakeActivityPollRepository polls;
  late RescheduleActivityWithPoll reschedule;

  setUp(() {
    activities = _RecordingActivityRepository();
    polls = FakeActivityPollRepository()
      ..existing = ActivityPoll(id: 'poll-1', activityId: 'a1', deadline: DateTime.utc(2026, 12, 19, 22));
    reschedule = RescheduleActivityWithPoll(SaveActivity(activities), polls);
  });

  Future<Result<ActivityPollSaveOutcome>> call(ActivityDraft draft, {DateTime? deadline}) =>
      reschedule(draft, timeZone: ClubTimeZone.portoVelho, deadline: deadline);

  group('ActivityDraft.changesDates', () {
    // REQ-059: a new activity has no date to change
    test('should not report a date change on a new activity', () {
      expect(_draft(startDate: _newDate).changesDates, isFalse);
    });

    // REQ-059: editing only the name keeps the dates
    test('should not report a date change when the dates are the same', () {
      expect(_draft(original: _dinner(), name: 'Jantar').changesDates, isFalse);
    });

    // REQ-059: the dinner of 20/12 moves to 27/12
    test('should report a date change when the dinner moves', () {
      expect(_moved().changesDates, isTrue);
    });

    // REQ-059: only the end date moves from 20/12 to 21/12
    test('should report a date change when only the end date changes', () {
      expect(_draft(original: _dinner(), endDate: DateTime(2026, 12, 21)).changesDates, isTrue);
    });
  });

  group('RescheduleActivityWithPoll', () {
    // REQ-059: dinner of 20/12 with a poll moves to 27/12 with a new deadline on 26/12 at 18h00
    test('should save the activity and restart the poll when the date changes with a new deadline', () async {
      final result = await call(_moved(), deadline: _newDeadline);

      expect(result, const Success(ActivityPollSaveOutcome.saved('a1')));
      expect(polls.lookedUp, ['a1']);
      expect(activities.updateWithDateRangeCalls, 1);
      expect(activities.lastRange, (startDate: _newDate, endDate: _newDate));
      // The club is in Rondonia (UTC-4).
      expect(polls.restarted, [(activityId: 'a1', deadline: DateTime.utc(2026, 12, 26, 22))]);
    });

    // REQ-059: dinner of 20/12 moves to 27/12 without a new deadline: 0 changes saved
    test('should reject without saving when the date changes and the deadline is missing', () async {
      final result = await call(_moved());

      expect(result, const Success(ActivityPollSaveOutcome.rejected(ActivityPollError.deadlineMissing)));
      expect(activities.updateWithDateRangeCalls, 0);
      expect(polls.restarted, isEmpty);
    });

    // REQ-059: editing only the name of a dinner with a poll leaves the poll alone
    test('should save without reading the poll when the dates do not change', () async {
      final result = await call(_draft(original: _dinner(), name: 'Jantar'));

      expect(result, const Success(ActivityPollSaveOutcome.saved('a1')));
      expect(activities.updateWithDateRangeCalls, 1);
      expect(polls.lookedUp, isEmpty);
      expect(polls.restarted, isEmpty);
    });

    // REQ-059: an activity without a poll changes its date and nothing is restarted
    test('should save without restarting when the activity has no poll', () async {
      polls.existing = null;

      final result = await call(_moved());

      expect(result, const Success(ActivityPollSaveOutcome.saved('a1')));
      expect(polls.lookedUp, ['a1']);
      expect(activities.updateWithDateRangeCalls, 1);
      expect(polls.restarted, isEmpty);
    });

    // REQ-059: a new deadline on 28/12 at 10h00, after the activity of 27/12, is accepted
    test('should accept a new deadline after the activity', () async {
      final result = await call(_moved(), deadline: DateTime(2026, 12, 28, 10));

      expect(result, const Success(ActivityPollSaveOutcome.saved('a1')));
      expect(polls.restarted, [(activityId: 'a1', deadline: DateTime.utc(2026, 12, 28, 14))]);
    });

    // REQ-059: an activity with attendances keeps its dates locked and the poll is not read
    test('should defer to the dates lock without reading the poll', () async {
      final result = await call(_moved(original: _dinner(attendanceCount: 1)), deadline: _newDeadline);

      expect(result.failureOrNull!.message, S.activityDatesLocked);
      expect(activities.updateWithDateRangeCalls, 0);
      expect(polls.lookedUp, isEmpty);
      expect(polls.restarted, isEmpty);
    });

    // REQ-059: when the poll cannot be read, nothing is written
    test('should not save when the poll cannot be read', () async {
      polls.ofActivityResult = const Result<ActivityPoll?>.failure(NetworkFailure());

      final result = await call(_moved(), deadline: _newDeadline);

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(activities.updateWithDateRangeCalls, 0);
      expect(polls.restarted, isEmpty);
    });

    // REQ-059: when the activity is not saved, the poll is not restarted
    test('should not restart the poll when the activity is not saved', () async {
      activities.updateResult = const Result<Activity>.failure(NetworkFailure());

      final result = await call(_moved(), deadline: _newDeadline);

      expect(result.failureOrNull, isA<NetworkFailure>());
      expect(activities.updateWithDateRangeCalls, 1);
      expect(polls.restarted, isEmpty);
    });

    // REQ-059: the restart fails after the activity is saved
    test('should return pollNotSaved when the restart fails', () async {
      polls.restartResult = const Result<ActivityPoll>.failure(NetworkFailure());

      final result = await call(_moved(), deadline: _newDeadline);

      expect(result, const Success(ActivityPollSaveOutcome.pollNotSaved('a1', NetworkFailure())));
      expect(activities.updateWithDateRangeCalls, 1);
      expect(polls.restarted, hasLength(1));
    });
  });
}
