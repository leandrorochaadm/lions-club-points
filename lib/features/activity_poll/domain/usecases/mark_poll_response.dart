import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response_rules.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_result_repository.dart';

/// The board marks the poll answer of a member of the club, itself included.
// REQ-069
class MarkPollResponse {
  const MarkPollResponse(this._results);

  final PollResultRepository _results;

  /// Checks the answer and only then saves it for [memberId]. A refused answer comes back as its [PollAnswerError].
  // REQ-069: same checks as the member's answer, but the deadline of the poll is not checked: the board marks even
  // after it
  Future<Result<PollAnswerError?>> call({
    required Activity activity,
    required String memberId,
    required Map<DateTime, PollChoice?> choices,
    int? guestCount,
  }) async {
    // REQ-066: a canceled activity takes no answer
    if (activity.isCanceled) return const Result.success(PollAnswerError.activityCanceled);

    final refusal = PollResponseRules.check(activity: activity, choices: choices, guestCount: guestCount);
    if (refusal != null) return Result.success(refusal);

    final chosen = {for (final MapEntry(:key, :value) in PollResponseRules.byDay(choices).entries) key: value!};

    return _results.mark(
      activityId: activity.id,
      memberId: memberId,
      choices: chosen,
      // REQ-062: without any "going" there are no guests
      guestCount: chosen.containsValue(PollChoice.going) ? guestCount! : PollResponseRules.minGuestCount,
    );
  }
}
