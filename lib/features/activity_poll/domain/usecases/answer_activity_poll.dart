import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response_rules.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_response_repository.dart';

/// Answers the poll of an activity.
// REQ-065: an answer is not an attendance. This use case only gets the [PollResponseRepository], so "going" never
// creates nor counts an attendance; on the activity day the member marks it like in any other activity.
class AnswerActivityPoll {
  const AnswerActivityPoll(this._responses);

  final PollResponseRepository _responses;

  /// Checks the answer and only then saves it. A refused answer comes back as its [PollAnswerError].
  // REQ-062
  Future<Result<PollAnswerError?>> call({
    required Activity activity,
    required ActivityPoll poll,
    required Map<DateTime, PollChoice?> choices,
    required DateTime now,
    int? guestCount,
  }) async {
    // REQ-066: a canceled activity takes no answer, whatever the deadline and the answer
    if (activity.isCanceled) return const Result.success(PollAnswerError.activityCanceled);

    // REQ-063: the deadline comes before any check of the answer
    if (!poll.isOpenAt(now)) return const Result.success(PollAnswerError.pollClosed);

    final refusal = PollResponseRules.check(activity: activity, choices: choices, guestCount: guestCount);
    if (refusal != null) return Result.success(refusal);

    final chosen = {for (final MapEntry(:key, :value) in PollResponseRules.byDay(choices).entries) key: value!};

    return _responses.answer(
      activityId: activity.id,
      choices: chosen,
      // REQ-062: without any "going" there are no guests
      guestCount: chosen.containsValue(PollChoice.going) ? guestCount! : PollResponseRules.minGuestCount,
    );
  }
}
