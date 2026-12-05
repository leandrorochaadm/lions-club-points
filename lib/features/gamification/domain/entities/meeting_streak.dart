import 'package:equatable/equatable.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';

/// How many meetings in a row, from the newest back, the member has an approved attendance in.
// REQ-081
class MeetingStreak extends Equatable {
  const MeetingStreak({required this.count});

  // REQ-081
  final int count;

  /// Counts the streak from [activities], the meetings whose type counts in the streak, newest first, each with the
  /// member's own attendances. [today] is the day on the club clock. There is no cut at the turn of the year.
  // REQ-081
  static MeetingStreak from({required List<MemberActivity> activities, required DateTime today}) {
    var count = 0;
    for (final item in activities) {
      switch (_outcomeOf(item, today)) {
        case _MeetingOutcome.counts:
          count++;
        case _MeetingOutcome.skipped:
          continue;
        case _MeetingOutcome.breaks:
          return MeetingStreak(count: count);
      }
    }
    return MeetingStreak(count: count);
  }

  // REQ-081
  static _MeetingOutcome _outcomeOf(MemberActivity item, DateTime today) {
    // A canceled meeting is skipped without breaking the streak.
    if (item.activity.isCanceled) return _MeetingOutcome.skipped;
    final statuses = {for (final attendance in item.attendances) attendance.status};
    // A meeting of several days counts with at least one approved day, even with another day rejected or pending.
    if (statuses.contains(AttendanceStatus.approved)) return _MeetingOutcome.counts;
    if (statuses.contains(AttendanceStatus.rejected)) return _MeetingOutcome.breaks;
    if (statuses.contains(AttendanceStatus.pending)) return _MeetingOutcome.skipped;
    // Without attendance: skipped while the deadline to mark is open, breaks once it is over.
    return item.activity.isSelfCheckInDeadlinePassedOn(today) ? _MeetingOutcome.breaks : _MeetingOutcome.skipped;
  }

  @override
  List<Object?> get props => [count];
}

/// What one meeting does to the streak.
// REQ-081
enum _MeetingOutcome { counts, skipped, breaks }
