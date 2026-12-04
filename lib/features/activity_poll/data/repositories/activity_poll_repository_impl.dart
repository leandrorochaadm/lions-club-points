import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/data/datasources/activity_poll_remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/activity_poll_repository.dart';

class ActivityPollRepositoryImpl implements ActivityPollRepository {
  const ActivityPollRepositoryImpl(this._remote);

  final ActivityPollRemoteDataSource _remote;

  @override
  Future<Result<ActivityPoll>> create({
    required String clubId,
    required String activityId,
    required DateTime deadline,
  }) => guard(() => _remote.create(clubId: clubId, activityId: activityId, deadline: deadline));

  @override
  Future<Result<ActivityPoll?>> ofActivity(String activityId) => guard(() => _remote.ofActivity(activityId));

  @override
  Future<Result<ActivityPoll>> restart({required String activityId, required DateTime deadline}) =>
      guard(() => _remote.restart(activityId: activityId, deadline: deadline));
}
