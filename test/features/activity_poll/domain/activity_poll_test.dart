import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_save_outcome.dart';

ActivityPoll _poll({String id = 'p1', String activityId = 'a1', DateTime? deadline}) =>
    ActivityPoll(id: id, activityId: activityId, deadline: deadline ?? DateTime.utc(2026, 12, 19, 22));

void main() {
  // REQ-058: polls with the same id, activity and deadline are equal
  test('should compare ActivityPoll by value', () {
    expect(_poll(), _poll());
    expect(_poll().hashCode, _poll().hashCode);
    expect(_poll(), isNot(_poll(id: 'p2')));
    expect(_poll(), isNot(_poll(activityId: 'a2')));
    expect(_poll(), isNot(_poll(deadline: DateTime.utc(2026, 12, 21, 14))));
  });

  // REQ-058: save outcomes are equal only with the same activity, error and poll failure
  test('should compare ActivityPollSaveOutcome by value', () {
    ActivityPollSaveOutcome saved(String id) => ActivityPollSaveOutcome.saved(id);
    ActivityPollSaveOutcome notSaved(String id, Failure failure) => ActivityPollSaveOutcome.pollNotSaved(id, failure);
    const rejected = ActivityPollSaveOutcome.rejected(ActivityPollError.deadlineMissing);

    expect(saved('a1'), saved('a1'));
    expect(saved('a1').hashCode, saved('a1').hashCode);
    expect(saved('a1'), isNot(saved('a2')));
    expect(notSaved('a1', const NetworkFailure()), notSaved('a1', const NetworkFailure()));
    expect(notSaved('a1', const NetworkFailure()).hashCode, notSaved('a1', const NetworkFailure()).hashCode);
    expect(notSaved('a1', const NetworkFailure()), isNot(notSaved('a2', const NetworkFailure())));
    expect(notSaved('a1', const NetworkFailure()), isNot(notSaved('a1', const PermissionDenied())));
    expect(notSaved('a1', const NetworkFailure()), isNot(saved('a1')));
    expect(rejected, isNot(saved('a1')));
  });

  // REQ-058: only the outcome with everything stored counts as saved
  test('should be saved only without error and poll failure', () {
    expect(const ActivityPollSaveOutcome.saved('a1').isSaved, isTrue);
    expect(const ActivityPollSaveOutcome.rejected(ActivityPollError.deadlineMissing).isSaved, isFalse);
    expect(const ActivityPollSaveOutcome.pollNotSaved('a1', NetworkFailure()).isSaved, isFalse);
  });

  // REQ-063: the poll with deadline 12/19 at 18h00 is open at 17h59 and closed at 18h00 and after
  test('should be open only before the deadline', () {
    final poll = _poll(deadline: DateTime.utc(2026, 12, 19, 21));

    expect(poll.isOpenAt(DateTime.utc(2026, 12, 19, 20, 59)), isTrue);
    expect(poll.isOpenAt(DateTime.utc(2026, 12, 19, 20, 59).toLocal()), isTrue);
    expect(poll.isOpenAt(DateTime.utc(2026, 12, 19, 21)), isFalse);
    expect(poll.isOpenAt(DateTime.utc(2026, 12, 19, 21).toLocal()), isFalse);
    expect(poll.isOpenAt(DateTime.utc(2026, 12, 19, 21, 1)), isFalse);
  });
}
