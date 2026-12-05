import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';

/// Poll answers of the signed-in member.
// REQ-062
abstract interface class PollResponseRepository {
  /// `null` when the member has not answered yet.
  Future<Result<PollResponse?>> mine(String activityId);

  /// `null` when the answer was saved.
  Future<Result<PollAnswerError?>> answer({
    required String activityId,
    required Map<DateTime, PollChoice> choices,
    required int guestCount,
  });
}
