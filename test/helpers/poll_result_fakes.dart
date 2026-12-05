import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_result_repository.dart';

class FakePollResultRepository implements PollResultRepository {
  /// Null answers with an empty list.
  Result<List<PollResultEntry>>? ofActivityResult;

  /// Activity ids asked to [ofActivity].
  final List<String> lookedUp = [];

  /// Answers the board marked through [mark].
  final List<({String activityId, String memberId, Map<DateTime, PollChoice> choices, int guestCount})> marked = [];

  /// Null answers with `Result.success(null)`.
  Result<PollAnswerError?>? markResult;

  /// When set, the mark is held until the test completes it.
  Completer<Result<PollAnswerError?>>? markHeld;

  @override
  Future<Result<List<PollResultEntry>>> ofActivity(String activityId) {
    lookedUp.add(activityId);
    return Future.value(ofActivityResult ?? const Result<List<PollResultEntry>>.success([]));
  }

  @override
  Future<Result<PollAnswerError?>> mark({
    required String activityId,
    required String memberId,
    required Map<DateTime, PollChoice> choices,
    required int guestCount,
  }) {
    marked.add((activityId: activityId, memberId: memberId, choices: choices, guestCount: guestCount));
    return markHeld?.future ?? Future.value(markResult ?? const Result<PollAnswerError?>.success(null));
  }
}
