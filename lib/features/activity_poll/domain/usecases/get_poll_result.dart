import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_result_repository.dart';

/// Gets the result of the poll of an activity.
// REQ-067
class GetPollResult {
  const GetPollResult(this._results);

  final PollResultRepository _results;

  Future<Result<PollResult>> call(Activity activity) async {
    return switch (await _results.ofActivity(activity.id)) {
      Failed(:final failure) => Result.failure(failure),
      Success(value: final entries) => Result.success(PollResult(days: activity.days, entries: entries)),
    };
  }
}
