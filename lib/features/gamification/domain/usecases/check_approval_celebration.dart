import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/member_attendance_repository.dart';
import 'package:lions_club_points/features/gamification/domain/entities/approval_celebration_plan.dart';
import 'package:lions_club_points/features/gamification/domain/repositories/seen_approval_repository.dart';

/// Tells how many points to celebrate for the approved attendances of the member not seen yet on the device, and
/// keeps them as seen. 0 means no celebration. A failure is passed on and nothing is kept as seen.
// REQ-080
class CheckApprovalCelebration {
  const CheckApprovalCelebration(this._attendances, this._seen);

  /// How many approved attendances are read per page.
  static const int pageSize = 500;

  final MemberAttendanceRepository _attendances;
  final SeenApprovalRepository _seen;

  // REQ-080
  Future<Result<int>> call(String memberId) async {
    final approved = await _readAllApproved();
    return approved.map((attendances) {
      final plan = ApprovalCelebrationPlan.from(approved: attendances, seenIds: _seen.seenOf(memberId));
      _seen.save(memberId, plan.seenIdsAfter);
      return plan.pointsToCelebrate;
    });
  }

  /// Every approved attendance of the signed-in member, page after page.
  Future<Result<List<Attendance>>> _readAllApproved() async {
    final all = <Attendance>[];
    var offset = 0;
    while (true) {
      final page = await _attendances.listMine(limit: pageSize, offset: offset, status: AttendanceStatus.approved);
      switch (page) {
        case Failed(:final failure):
          return Result.failure(failure);
        case Success(:final value):
          all.addAll(value);
          if (value.length < pageSize) return Result.success(all);
          offset += pageSize;
      }
    }
  }
}
