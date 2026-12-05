import 'package:equatable/equatable.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';

/// How many points to celebrate for the approved attendances not seen yet on the device, and the attendance ids seen
/// once this check is done.
// REQ-080
class ApprovalCelebrationPlan extends Equatable {
  const ApprovalCelebrationPlan({required this.pointsToCelebrate, required this.seenIdsAfter});

  /// The sum of the points of the approved attendances not seen yet; 0 means nothing to celebrate.
  // REQ-080
  final int pointsToCelebrate;

  /// The attendance ids to keep as seen on the device for the member.
  // REQ-080
  final Set<String> seenIdsAfter;

  /// Plans the celebration from every [approved] attendance of the member and the ids [seenIds] already seen on the
  /// device; a null [seenIds] means the member never signed in on the device, so every approved attendance is marked
  /// as seen without celebrating.
  // REQ-080
  static ApprovalCelebrationPlan from({required List<Attendance> approved, required Set<String>? seenIds}) {
    // A rejected, canceled or pending attendance is never celebrated.
    final approvedOnly = approved.where((attendance) => attendance.status == AttendanceStatus.approved);
    final seenIdsAfter = {...?seenIds, for (final attendance in approvedOnly) attendance.id};
    if (seenIds == null) return ApprovalCelebrationPlan(pointsToCelebrate: 0, seenIdsAfter: seenIdsAfter);
    final pointsToCelebrate = approvedOnly
        .where((attendance) => !seenIds.contains(attendance.id))
        .fold<int>(0, (sum, attendance) => sum + (attendance.points ?? 0));
    return ApprovalCelebrationPlan(pointsToCelebrate: pointsToCelebrate, seenIdsAfter: seenIdsAfter);
  }

  @override
  List<Object?> get props => [pointsToCelebrate, seenIdsAfter];
}
