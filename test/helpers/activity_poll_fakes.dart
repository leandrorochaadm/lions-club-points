import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/activity_poll_repository.dart';

class FakeActivityPollRepository implements ActivityPollRepository {
  final List<({String clubId, String activityId, DateTime deadline})> created = [];

  /// Null answers with a success carrying the data received.
  Result<ActivityPoll>? createResult;

  /// When set, the answer is held until the test completes it.
  Completer<Result<ActivityPoll>>? held;

  @override
  Future<Result<ActivityPoll>> create({
    required String clubId,
    required String activityId,
    required DateTime deadline,
  }) {
    created.add((clubId: clubId, activityId: activityId, deadline: deadline));
    return held?.future ??
        Future.value(
          createResult ?? Result.success(ActivityPoll(id: 'poll-1', activityId: activityId, deadline: deadline)),
        );
  }

  /// Poll answered by [ofActivity] when [ofActivityResult] is null.
  ActivityPoll? existing;

  Result<ActivityPoll?>? ofActivityResult;

  final List<String> lookedUp = [];

  final List<({String activityId, DateTime deadline})> restarted = [];

  /// Null answers with a success carrying the data received.
  Result<ActivityPoll>? restartResult;

  /// When set, the restart is held until the test completes it.
  Completer<Result<ActivityPoll>>? restartHeld;

  @override
  Future<Result<ActivityPoll?>> ofActivity(String activityId) {
    lookedUp.add(activityId);
    return Future.value(ofActivityResult ?? Result<ActivityPoll?>.success(existing));
  }

  @override
  Future<Result<ActivityPoll>> restart({required String activityId, required DateTime deadline}) {
    restarted.add((activityId: activityId, deadline: deadline));
    return restartHeld?.future ??
        Future.value(
          restartResult ?? Result.success(ActivityPoll(id: 'poll-1', activityId: activityId, deadline: deadline)),
        );
  }
}
