import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/domain/repositories/poll_result_repository.dart';

class FakePollResultRepository implements PollResultRepository {
  /// Null answers with an empty list.
  Result<List<PollResultEntry>>? ofActivityResult;

  /// Activity ids asked to [ofActivity].
  final List<String> lookedUp = [];

  @override
  Future<Result<List<PollResultEntry>>> ofActivity(String activityId) {
    lookedUp.add(activityId);
    return Future.value(ofActivityResult ?? const Result<List<PollResultEntry>>.success([]));
  }
}
