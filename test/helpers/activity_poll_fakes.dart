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
}
