import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/gamification/data/datasources/meeting_streak_remote_data_source.dart';
import 'package:lions_club_points/features/gamification/domain/repositories/meeting_streak_repository.dart';

// REQ-081
class MeetingStreakRepositoryImpl implements MeetingStreakRepository {
  const MeetingStreakRepositoryImpl(this._remote);

  final MeetingStreakRemoteDataSource _remote;

  @override
  Future<Result<List<MemberActivity>>> streakActivities() => guard(() => _remote.streakActivities());
}
