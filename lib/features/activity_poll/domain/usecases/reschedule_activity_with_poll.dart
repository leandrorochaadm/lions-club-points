import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_save_outcome.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/activity_poll_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

/// Saves an edited activity, starting its poll over when the dates move.
class RescheduleActivityWithPoll {
  const RescheduleActivityWithPoll(this._saveActivity, this._polls);

  final SaveActivity _saveActivity;
  final ActivityPollRepository _polls;

  /// [deadline] holds the numbers of the club clock, in [timeZone].
  ///
  /// With [ActivityPollSaveOutcome.pollNotSaved], send the same draft again.
  // REQ-059: a new date asks for a new poll deadline, which may fall before or after the activity
  Future<Result<ActivityPollSaveOutcome>> call(
    ActivityDraft draft, {
    required ClubTimeZone timeZone,
    DateTime? deadline,
  }) async {
    final original = draft.original;
    // Locked dates are refused by [SaveActivity], so the poll is not even read.
    if (original == null || !draft.changesDates || !original.canChangeDates) return _saveOnly(draft);

    switch (await _polls.ofActivity(original.id)) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(value: null):
        return _saveOnly(draft);
      case Success():
        if (deadline == null) {
          return const Result.success(ActivityPollSaveOutcome.rejected(ActivityPollError.deadlineMissing));
        }
        return _saveAndRestart(draft, timeZone.instantOf(deadline));
    }
  }

  Future<Result<ActivityPollSaveOutcome>> _saveOnly(ActivityDraft draft) async => switch (await _saveActivity(draft)) {
    Failed(:final failure) => Result.failure(failure),
    Success(value: final activityId) => Result.success(ActivityPollSaveOutcome.saved(activityId)),
  };

  Future<Result<ActivityPollSaveOutcome>> _saveAndRestart(ActivityDraft draft, DateTime deadline) async {
    switch (await _saveActivity(draft)) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(value: final activityId):
        final restarted = await _polls.restart(activityId: activityId, deadline: deadline);
        return Result.success(switch (restarted) {
          Failed(:final failure) => ActivityPollSaveOutcome.pollNotSaved(activityId, failure),
          Success() => ActivityPollSaveOutcome.saved(activityId),
        });
    }
  }
}
