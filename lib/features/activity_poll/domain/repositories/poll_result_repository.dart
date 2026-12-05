import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';

/// Poll answers of every member of the club, for the board.
// REQ-067
abstract interface class PollResultRepository {
  Future<Result<List<PollResultEntry>>> ofActivity(String activityId);

  /// Saves the answer of [memberId], replacing the one there was. A refused answer comes back as its [PollAnswerError].
  // REQ-069
  Future<Result<PollAnswerError?>> mark({
    required String activityId,
    required String memberId,
    required Map<DateTime, PollChoice> choices,
    required int guestCount,
  });
}
