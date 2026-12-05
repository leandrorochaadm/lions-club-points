import 'package:equatable/equatable.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_attendance_group.dart';

/// Everything waiting for a decision of the board, already in display order.
// REQ-034
class PendingApprovals extends Equatable {
  const PendingApprovals({this.attendanceGroups = const [], this.membershipRequests = const []});

  final List<PendingAttendanceGroup> attendanceGroups;
  final List<MembershipRequest> membershipRequests;

  // REQ-034
  bool get isEmpty => attendanceGroups.isEmpty && membershipRequests.isEmpty;

  /// Whether a decision just emptied the list: [before] had something waiting and nothing is left now. An empty
  /// list on opening, or one emptied without a decision, is told apart by who calls it.
  // REQ-084
  bool isClearedBy({required PendingApprovals before}) => !before.isEmpty && isEmpty;

  // REQ-038
  int get attendanceCount => attendanceGroups.fold(0, (total, group) => total + group.count);

  // REQ-038
  int get membershipRequestCount => membershipRequests.length;

  // REQ-038
  int get totalCount => attendanceCount + membershipRequestCount;

  /// Each member with a pending attendance counted once; membership requests are not counted.
  // REQ-083
  int get waitingMemberCount => {
    for (final group in attendanceGroups)
      for (final pending in group.attendances) pending.attendance.memberId,
  }.length;

  /// Calendar days, on the club clock, from the day the oldest pending attendance was marked until today; null
  /// when no pending attendance carries the instant it was marked.
  // REQ-083
  int? oldestWaitDays({required DateTime now, required ClubTimeZone timeZone}) {
    DateTime? oldest;
    for (final group in attendanceGroups) {
      for (final pending in group.attendances) {
        final createdAt = pending.attendance.createdAt;
        if (createdAt != null && (oldest == null || createdAt.isBefore(oldest))) oldest = createdAt;
      }
    }
    if (oldest == null) return null;
    final days = _utcDay(timeZone.localDateOf(now)).difference(_utcDay(timeZone.localDateOf(oldest))).inDays;
    // A marking ahead of the device clock counts as today.
    return days < 0 ? 0 : days;
  }

  /// UTC midnight of [date], so the difference in days ignores the daylight saving time of the device.
  static DateTime _utcDay(DateTime date) => DateTime.utc(date.year, date.month, date.day);

  @override
  List<Object?> get props => [attendanceGroups, membershipRequests];
}
