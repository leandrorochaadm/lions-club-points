import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_save_outcome.dart';
import 'package:lions_club_points/features/activity_poll/domain/usecases/save_activity_with_poll.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:mocktail/mocktail.dart';

import '../../../helpers/activity_poll_fakes.dart';

class _MockSaveActivity extends Mock implements SaveActivity {}

ActivityDraft _draft({String? id, String name = 'Jantar', DateTime? date}) => ActivityDraft(
  id: id,
  clubId: 'club-modelo',
  activityTypeId: 't1',
  name: name,
  startDate: date ?? DateTime(2026, 12, 20),
  endDate: date ?? DateTime(2026, 12, 20),
  points: 10,
  participantIds: const {},
);

void main() {
  late _MockSaveActivity saveActivity;
  late FakeActivityPollRepository polls;
  late SaveActivityWithPoll useCase;

  setUpAll(() => registerFallbackValue(_draft()));

  setUp(() {
    saveActivity = _MockSaveActivity();
    polls = FakeActivityPollRepository();
    useCase = SaveActivityWithPoll(saveActivity, polls);
    when(() => saveActivity(any())).thenAnswer((_) async => const Result.success('a1'));
  });

  Future<Result<ActivityPollSaveOutcome>> save(
    ActivityDraft draft, {
    bool hasPoll = true,
    DateTime? deadline,
    ClubTimeZone timeZone = ClubTimeZone.portoVelho,
  }) => useCase(draft, hasPoll: hasPoll, deadline: deadline, timeZone: timeZone);

  group('SaveActivityWithPoll', () {
    // REQ-058: dinner of 12/20 with a poll and deadline 12/19 at 18:00: 1 activity with a poll
    test(
      'should save the activity and create one poll at 19/12 18:00 club time when the poll has a deadline',
      () async {
        final draft = _draft();

        final result = await save(draft, deadline: DateTime(2026, 12, 19, 18));

        expect(result, const Success(ActivityPollSaveOutcome.saved('a1')));
        expect(result.valueOrNull!.isSaved, isTrue);
        expect(verify(() => saveActivity(captureAny())).captured, [same(draft)]);
        expect(polls.created, [(clubId: 'club-modelo', activityId: 'a1', deadline: DateTime.utc(2026, 12, 19, 22))]);
      },
    );

    // REQ-058: dinner of 12/20 with a poll and an empty deadline: 0 activities saved, poll deadline warning
    test('should save nothing and return deadlineMissing when the deadline is empty', () async {
      final result = await save(_draft());

      expect(result, const Success(ActivityPollSaveOutcome.rejected(ActivityPollError.deadlineMissing)));
      expect(result.valueOrNull!.isSaved, isFalse);
      expect(result.valueOrNull!.activityId, isNull);
      verifyNever(() => saveActivity(any()));
      expect(polls.created, isEmpty);
    });

    // REQ-058: dinner of 12/20 with a poll and deadline 12/21 at 10:00, after the activity: 1 activity saved
    test('should accept a deadline after the activity', () async {
      final result = await save(_draft(), deadline: DateTime(2026, 12, 21, 10));

      expect(result, const Success(ActivityPollSaveOutcome.saved('a1')));
      verify(() => saveActivity(any())).called(1);
      expect(polls.created.single.deadline, DateTime.utc(2026, 12, 21, 14));
    });

    // REQ-058: regular meeting of 08/05 without a poll: 1 activity saved, 0 polls
    test('should save the activity without a poll when hasPoll is false', () async {
      final draft = _draft(name: 'Reunião ordinária', date: DateTime(2026, 8, 5));

      final result = await save(draft, hasPoll: false, deadline: DateTime(2026, 8, 4, 18));

      expect(result, const Success(ActivityPollSaveOutcome.saved('a1')));
      verify(() => saveActivity(any())).called(1);
      expect(polls.created, isEmpty);
    });

    // REQ-058: the deadline of 12/19 at 18:00 is read on the club clock of the club time zone
    test('should convert the deadline with the club time zone', () async {
      await save(_draft(), deadline: DateTime(2026, 12, 19, 18), timeZone: ClubTimeZone.saoPaulo);

      expect(polls.created.single.deadline, DateTime.utc(2026, 12, 19, 21));
    });

    // REQ-058: when the activity is refused, its failure comes back and no poll is created
    test('should return the activity failure and not create a poll', () async {
      const failure = ValidationFailure(S.activityEndBeforeStart, field: ActivityDraft.endDateField);
      when(() => saveActivity(any())).thenAnswer((_) async => const Result.failure(failure));

      final result = await save(_draft(), deadline: DateTime(2026, 12, 19, 18));

      expect(result.failureOrNull, same(failure));
      expect(polls.created, isEmpty);
    });

    // REQ-058: when only the poll fails, the id of the saved activity is kept
    test('should keep the saved activity id when only the poll fails', () async {
      polls.createResult = const Result.failure(NetworkFailure());

      final result = await save(_draft(), deadline: DateTime(2026, 12, 19, 18));

      expect(result, const Success(ActivityPollSaveOutcome.pollNotSaved('a1', NetworkFailure())));
      final outcome = result.valueOrNull!;
      expect(outcome.isSaved, isFalse);
      expect(outcome.activityId, 'a1');
      expect(outcome.pollFailure, const NetworkFailure());
      expect(outcome.error, isNull);
    });

    // REQ-058: sending again with the saved id changes the activity and creates the poll
    test('should create the poll on retry without creating another activity', () async {
      polls.createResult = const Result.failure(NetworkFailure());
      final first = await save(_draft(), deadline: DateTime(2026, 12, 19, 18));
      polls.createResult = null;

      final retry = await save(_draft(id: first.valueOrNull!.activityId), deadline: DateTime(2026, 12, 19, 18));

      expect(retry, const Success(ActivityPollSaveOutcome.saved('a1')));
      final drafts = verify(() => saveActivity(captureAny())).captured.cast<ActivityDraft>();
      expect(drafts.map((draft) => draft.id), [null, 'a1']);
      expect(polls.created.last, (clubId: 'club-modelo', activityId: 'a1', deadline: DateTime.utc(2026, 12, 19, 22)));
    });
  });
}
