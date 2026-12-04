import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';

abstract interface class ActivityPollRepository {
  // REQ-058
  Future<Result<ActivityPoll>> create({required String clubId, required String activityId, required DateTime deadline});
}
