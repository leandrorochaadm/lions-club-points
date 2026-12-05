import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/gamification/domain/entities/meeting_streak.dart';
import 'package:lions_club_points/features/gamification/domain/repositories/meeting_streak_repository.dart';

/// Counts the meeting streak of the signed-in member. A failure is passed on, never turned into a streak of 0.
// REQ-081
class GetMeetingStreak {
  const GetMeetingStreak(this._repository);

  final MeetingStreakRepository _repository;

  /// [today] is the day on the club clock.
  Future<Result<MeetingStreak>> call({required DateTime today}) async => (await _repository.streakActivities()).map(
    (activities) => MeetingStreak.from(activities: activities, today: today),
  );
}
