import 'package:equatable/equatable.dart';

/// Pending approvals reminder of a club: what it covers.
// REQ-039
class ApprovalReminder extends Equatable {
  const ApprovalReminder({required this.clubId, required this.attendanceCount, required this.requestCount});

  final String clubId;
  final int attendanceCount;
  final int requestCount;

  @override
  List<Object?> get props => [clubId, attendanceCount, requestCount];
}
