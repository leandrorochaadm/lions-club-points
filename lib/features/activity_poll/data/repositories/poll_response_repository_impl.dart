import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/data/datasources/poll_response_remote_data_source.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_response_repository.dart';

class PollResponseRepositoryImpl implements PollResponseRepository {
  const PollResponseRepositoryImpl(this._remote);

  final PollResponseRemoteDataSource _remote;

  @override
  Future<Result<PollResponse?>> mine(String activityId) => guard(() => _remote.mine(activityId));

  @override
  Future<Result<PollAnswerError?>> answer({
    required String activityId,
    required Map<DateTime, PollChoice> choices,
    required int guestCount,
  }) => guard(() => _remote.answer(activityId: activityId, choices: choices, guestCount: guestCount));
}
