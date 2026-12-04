import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/usecases/save_activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_save_outcome.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/activity_poll_repository.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

/// Saves an activity with or without a poll.
class SaveActivityWithPoll {
  const SaveActivityWithPoll(this._saveActivity, this._polls);

  final SaveActivity _saveActivity;
  final ActivityPollRepository _polls;

  /// [deadline] holds the numbers of the club clock, in [timeZone].
  ///
  /// With [ActivityPollSaveOutcome.pollNotSaved], send again with its activity id as the draft id.
  // REQ-058: a poll needs a deadline, which may fall before or after the activity
  Future<Result<ActivityPollSaveOutcome>> call(
    ActivityDraft draft, {
    required bool hasPoll,
    required ClubTimeZone timeZone,
    DateTime? deadline,
  }) async {
    if (hasPoll && deadline == null) {
      return const Result.success(ActivityPollSaveOutcome.rejected(ActivityPollError.deadlineMissing));
    }

    final saved = await _saveActivity(draft);

    switch (saved) {
      case Failed(:final failure):
        return Result.failure(failure);
      case Success(value: final activityId):
        if (!hasPoll) return Result.success(ActivityPollSaveOutcome.saved(activityId));

        final created = await _polls.create(
          clubId: draft.clubId,
          activityId: activityId,
          deadline: timeZone.instantOf(deadline!),
        );
        return Result.success(switch (created) {
          Failed(:final failure) => ActivityPollSaveOutcome.pollNotSaved(activityId, failure),
          Success() => ActivityPollSaveOutcome.saved(activityId),
        });
    }
  }
}
