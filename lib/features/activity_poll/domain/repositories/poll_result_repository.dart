import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';

/// Poll answers of every member of the club, for the board.
// REQ-067
abstract interface class PollResultRepository {
  Future<Result<List<PollResultEntry>>> ofActivity(String activityId);
}
