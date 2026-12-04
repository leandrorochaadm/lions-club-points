import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/member_activity_repository.dart';

class FakeMemberActivityRepository implements MemberActivityRepository {
  /// How many times [list] was called.
  int calls = 0;

  /// The answer of [list]; null means success with [activities].
  Result<List<MemberActivity>>? result;

  List<MemberActivity> activities = [];

  /// When set, [list] only answers once it completes.
  Completer<Result<List<MemberActivity>>>? held;

  @override
  Future<Result<List<MemberActivity>>> list() {
    calls++;
    return held?.future ?? Future.value(result ?? Result.success(activities));
  }
}
