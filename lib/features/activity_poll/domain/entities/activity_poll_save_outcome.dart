import 'package:equatable/equatable.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll_error.dart';

/// What saving an activity with its poll did.
// REQ-058
class ActivityPollSaveOutcome extends Equatable {
  /// The activity, and the poll when asked for, are stored.
  const ActivityPollSaveOutcome.saved(String this.activityId) : error = null, pollFailure = null;

  /// Nothing is stored.
  const ActivityPollSaveOutcome.rejected(ActivityPollError this.error) : activityId = null, pollFailure = null;

  /// The activity is stored, the poll is not.
  const ActivityPollSaveOutcome.pollNotSaved(String this.activityId, Failure this.pollFailure) : error = null;

  final String? activityId;
  final ActivityPollError? error;
  final Failure? pollFailure;

  bool get isSaved => activityId != null && error == null && pollFailure == null;

  @override
  List<Object?> get props => [activityId, error, pollFailure];
}
