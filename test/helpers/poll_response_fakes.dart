import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_response_repository.dart';

/// Day of the single-day dinner.
final DateTime dinnerDay = DateTime(2026, 12, 20);

Activity dinnerActivity({DateTime? endDate}) => Activity(
  id: 'a1',
  clubId: 'c1',
  activityTypeId: 't1',
  typeName: 'Jantar',
  name: 'Jantar de confraternização',
  startDate: dinnerDay,
  endDate: endDate,
  points: 10,
);

final ActivityPoll dinnerPoll = ActivityPoll(id: 'p1', activityId: 'a1', deadline: DateTime.utc(2026, 12, 19, 21));

/// Instant before the deadline of [dinnerPoll].
final DateTime beforeDinnerDeadline = DateTime.utc(2026, 12, 2, 12);

class FakePollResponseRepository implements PollResponseRepository {
  final List<({String activityId, Map<DateTime, PollChoice> choices, int guestCount})> answered = [];

  /// Null answers with `Result.success(null)`.
  Result<PollAnswerError?>? answerResult;

  /// When set, the answer is held until the test completes it.
  Completer<Result<PollAnswerError?>>? answerHeld;

  /// Null answers with `Result.success(null)`.
  Result<PollResponse?>? mineResult;

  /// Activity ids asked to [mine].
  final List<String> lookedUp = [];

  @override
  Future<Result<PollResponse?>> mine(String activityId) {
    lookedUp.add(activityId);
    return Future.value(mineResult ?? const Result<PollResponse?>.success(null));
  }

  @override
  Future<Result<PollAnswerError?>> answer({
    required String activityId,
    required Map<DateTime, PollChoice> choices,
    required int guestCount,
  }) {
    answered.add((activityId: activityId, choices: choices, guestCount: guestCount));
    return answerHeld?.future ?? Future.value(answerResult ?? const Result<PollAnswerError?>.success(null));
  }
}
