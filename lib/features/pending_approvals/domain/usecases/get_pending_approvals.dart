import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/attendance_approval_repository.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/repositories/membership_decision_repository.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_approvals.dart';
import 'package:lions_club_points/features/pending_approvals/domain/entities/pending_attendance_group.dart';

/// Builds the pending approvals: attendance groups first, then membership requests.
/// Only activities not canceled form a group.
// REQ-034, REQ-054
class GetPendingApprovals {
  const GetPendingApprovals(this._attendances, this._membershipRequests);

  final AttendanceApprovalRepository _attendances;
  final MembershipDecisionRepository _membershipRequests;

  // REQ-034
  Future<Result<PendingApprovals>> call() async {
    final attendances = await _attendances.pending();
    switch (attendances) {
      case Failed(:final failure):
        return Result<PendingApprovals>.failure(failure);
      case Success(value: final pending):
        switch (await _membershipRequests.pending()) {
          case Failed(:final failure):
            return Result<PendingApprovals>.failure(failure);
          case Success(value: final requests):
            return Result<PendingApprovals>.success(
              PendingApprovals(attendanceGroups: _group(pending), membershipRequests: _oldestFirst(requests)),
            );
        }
    }
  }

  /// One group per activity not canceled, from the oldest activity to the newest.
  // REQ-034
  static List<PendingAttendanceGroup> _group(List<PendingAttendance> attendances) {
    final byActivity = <String, List<PendingAttendance>>{};
    for (final item in attendances) {
      if (item.attendance.status != AttendanceStatus.pending) continue;
      // REQ-054
      if (item.activity.isCanceled) continue;
      byActivity.putIfAbsent(item.activity.id, () => []).add(item);
    }
    return [
      for (final items in byActivity.values)
        PendingAttendanceGroup(activity: items.first.activity, attendances: items..sort(_compareAttendances)),
    ]..sort(_compareGroups);
  }

  static int _compareGroups(PendingAttendanceGroup a, PendingAttendanceGroup b) {
    final byDate = a.activity.startDate.compareTo(b.activity.startDate);
    if (byDate != 0) return byDate;
    final byName = a.activity.name.compareTo(b.activity.name);
    return byName != 0 ? byName : a.activity.id.compareTo(b.activity.id);
  }

  static int _compareAttendances(PendingAttendance a, PendingAttendance b) {
    final byDay = a.attendance.day.compareTo(b.attendance.day);
    if (byDay != 0) return byDay;
    final byName = a.member.comparableName.compareTo(b.member.comparableName);
    return byName != 0 ? byName : a.attendance.id.compareTo(b.attendance.id);
  }

  // REQ-034
  static List<MembershipRequest> _oldestFirst(List<MembershipRequest> requests) => [...requests]
    ..sort((a, b) {
      final byDate = a.createdAt.compareTo(b.createdAt);
      return byDate != 0 ? byDate : a.id.compareTo(b.id);
    });
}
