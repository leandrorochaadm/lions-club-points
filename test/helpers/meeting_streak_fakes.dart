import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/gamification/domain/repositories/meeting_streak_repository.dart';

class FakeMeetingStreakRepository implements MeetingStreakRepository {
  /// How many times [streakActivities] was called.
  int calls = 0;

  /// The answer of [streakActivities]; null means success with [activities].
  Result<List<MemberActivity>>? result;

  List<MemberActivity> activities = [];

  /// When set, [streakActivities] only answers once it completes.
  Completer<Result<List<MemberActivity>>>? held;

  @override
  Future<Result<List<MemberActivity>>> streakActivities() {
    calls++;
    return held?.future ?? Future.value(result ?? Result.success(activities));
  }
}
