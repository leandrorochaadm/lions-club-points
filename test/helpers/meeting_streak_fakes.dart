import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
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

/// A one-day meeting whose type counts in the streak, with the member's own attendance when [status] is given.
MemberActivity streakMeeting(String id, DateTime date, {AttendanceStatus? status}) => MemberActivity(
  activity: Activity(
    id: id,
    clubId: 'c1',
    activityTypeId: 'type-meeting',
    typeName: 'Reunião ordinária',
    name: 'Reunião de $id',
    startDate: date,
    endDate: date,
    points: 5,
  ),
  attendances: [
    if (status != null) Attendance(id: 'att-$id', activityId: id, memberId: 'joao', day: date, status: status),
  ],
);
