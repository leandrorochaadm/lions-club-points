import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/data/datasources/poll_result_remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_result_repository.dart';

class PollResultRepositoryImpl implements PollResultRepository {
  const PollResultRepositoryImpl(this._remote);

  final PollResultRemoteDataSource _remote;

  // REQ-067
  @override
  Future<Result<List<PollResultEntry>>> ofActivity(String activityId) => guard(() => _remote.ofActivity(activityId));
}
