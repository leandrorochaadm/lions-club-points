import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/member_activity_repository.dart';

/// Lists the activities of the member's club. The server chooses the club, and a
/// failure is passed on, never turned into an empty list.
// REQ-018
class ListMemberActivities {
  const ListMemberActivities(this._repository);

  final MemberActivityRepository _repository;

  /// [today] is the day on the club clock. While it is unknown the server list is kept as it came.
  Future<Result<List<MemberActivity>>> call({DateTime? today}) async {
    final result = await _repository.list();
    if (today == null) return result;
    return switch (result) {
      // REQ-020: an activity whose deadline has passed leaves the member list
      Success(:final value) => Result.success([
        for (final item in value)
          if (!item.activity.isSelfCheckInDeadlinePassedOn(today) && !_isCanceledPollGoneOn(item, today)) item,
      ]),
      Failed() => result,
    };
  }

  /// Whether [item] is a canceled activity with a poll whose first day has ended by [today].
  /// Mirrors the server list (`member_activities`).
  // REQ-066: shown until the end of the first day of the activity
  static bool _isCanceledPollGoneOn(MemberActivity item, DateTime today) {
    if (!item.hasPoll || !item.activity.isCanceled) return false;
    final start = item.activity.startDate;
    return DateTime(today.year, today.month, today.day).isAfter(DateTime(start.year, start.month, start.day));
  }
}
