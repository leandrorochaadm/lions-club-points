import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/domain/repositories/activity_repository.dart';

/// Looks for another activity of the same type, not canceled, on any day of the given range.
// REQ-056
class FindDuplicateActivity {
  const FindDuplicateActivity(this._repository);

  final ActivityRepository _repository;

  Future<Result<Activity?>> call({
    required String clubId,
    required String activityTypeId,
    required DateTime startDate,
    required DateTime endDate,
    Activity? original,
  }) async {
    final check = needsCheck(
      activityTypeId: activityTypeId,
      startDate: startDate,
      endDate: endDate,
      original: original,
    );
    // An invalid range is refused later, when saving.
    if (!check || !Activity.isValidDateRange(startDate, endDate)) return const Result.success(null);

    final lastYear = LionsYear.fromDate(endDate);
    var year = LionsYear.fromDate(startDate);
    while (true) {
      switch (await _repository.listByYear(clubId, year)) {
        case Failed(:final failure):
          return Result.failure(failure);
        case Success(:final value):
          for (final activity in value) {
            if (!activity.isCanceled &&
                activity.activityTypeId == activityTypeId &&
                activity.id != original?.id &&
                activity.sharesDayWith(startDate, endDate)) {
              return Result.success(activity);
            }
          }
      }
      if (year == lastYear) return const Result.success(null);
      year = year.next;
    }
  }

  /// A new activity is always checked; an edited one only when its type or one of its days changes.
  // REQ-056
  static bool needsCheck({
    required String activityTypeId,
    required DateTime startDate,
    required DateTime endDate,
    Activity? original,
  }) =>
      original == null ||
      activityTypeId != original.activityTypeId ||
      !_isSameDay(startDate, original.startDate) ||
      !_isSameDay(endDate, original.endDate);

  static bool _isSameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}
