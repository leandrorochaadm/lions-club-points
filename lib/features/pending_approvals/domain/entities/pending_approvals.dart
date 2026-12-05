import 'package:equatable/equatable.dart';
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

  // REQ-038
  int get attendanceCount => attendanceGroups.fold(0, (total, group) => total + group.count);

  // REQ-038
  int get membershipRequestCount => membershipRequests.length;

  // REQ-038
  int get totalCount => attendanceCount + membershipRequestCount;

  @override
  List<Object?> get props => [attendanceGroups, membershipRequests];
}
