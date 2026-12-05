import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';

/// Marks or unmarks an activity type as Conta na sequência.
///
/// REQ-082: the board of the club chooses which types count in the meeting
/// streak. Who may change it is authorization, checked by the server.
class SetActivityTypeCountsForStreak {
  const SetActivityTypeCountsForStreak(this._writer);

  final ActivityTypeStreakWriter _writer;

  Future<Result<void>> call({required String id, required bool value}) =>
      _writer.setCountsForStreak(id: id, value: value);
}
