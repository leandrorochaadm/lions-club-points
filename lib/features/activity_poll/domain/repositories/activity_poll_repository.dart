import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';

abstract interface class ActivityPollRepository {
  // REQ-058
  Future<Result<ActivityPoll>> create({required String clubId, required String activityId, required DateTime deadline});

  /// Null means the activity has no poll.
  // REQ-059
  Future<Result<ActivityPoll?>> ofActivity(String activityId);

  /// Starts the poll of the activity over with [deadline], a UTC instant.
  // REQ-059
  Future<Result<ActivityPoll>> restart({required String activityId, required DateTime deadline});
}
