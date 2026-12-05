import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/data/datasources/poll_result_remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_result_repository.dart';

class PollResultRepositoryImpl implements PollResultRepository {
  const PollResultRepositoryImpl(this._remote);

  final PollResultRemoteDataSource _remote;

  // REQ-067
  @override
  Future<Result<List<PollResultEntry>>> ofActivity(String activityId) => guard(() => _remote.ofActivity(activityId));

  // REQ-069
  @override
  Future<Result<PollAnswerError?>> mark({
    required String activityId,
    required String memberId,
    required Map<DateTime, PollChoice> choices,
    required int guestCount,
  }) => guard(() => _remote.mark(activityId: activityId, memberId: memberId, choices: choices, guestCount: guestCount));
}
