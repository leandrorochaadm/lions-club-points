import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';

/// Reads the meetings of the signed-in member's club whose type counts in the streak, newest first, with the
/// member's own attendances.
// REQ-081
abstract interface class MeetingStreakRepository {
  Future<Result<List<MemberActivity>>> streakActivities();
}
