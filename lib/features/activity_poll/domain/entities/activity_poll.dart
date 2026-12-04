import 'package:equatable/equatable.dart';

/// Poll of an activity.
// REQ-058
class ActivityPoll extends Equatable {
  const ActivityPoll({required this.id, required this.activityId, required this.deadline});

  final String id;
  final String activityId;

  /// REQ-058: instant (UTC) of the poll deadline.
  final DateTime deadline;

  @override
  List<Object?> get props => [id, activityId, deadline];
}
