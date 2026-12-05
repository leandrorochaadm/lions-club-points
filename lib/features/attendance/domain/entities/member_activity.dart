import 'package:equatable/equatable.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';

/// An activity as the member sees it in their own list.
// REQ-018
class MemberActivity extends Equatable {
  const MemberActivity({required this.activity, this.attendances = const [], this.poll});

  final Activity activity;

  /// The member's own attendances in this activity.
  // REQ-022
  final List<Attendance> attendances;

  /// The poll of the activity, when it has one.
  // REQ-052
  final ActivityPoll? poll;

  // REQ-052
  bool get hasPoll => poll != null;

  /// The member's attendance in [day], ignoring the time of day.
  // REQ-022
  Attendance? attendanceOn(DateTime day) {
    for (final attendance in attendances) {
      final marked = attendance.day;
      if (marked.year == day.year && marked.month == day.month && marked.day == day.day) return attendance;
    }
    return null;
  }

  @override
  List<Object?> get props => [activity, attendances, poll];
}
