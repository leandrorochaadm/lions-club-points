import 'package:equatable/equatable.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

/// A pending attendance read by the board, along with its member and activity.
// REQ-034
class PendingAttendance extends Equatable {
  const PendingAttendance({required this.attendance, required this.member, required this.activity});

  final Attendance attendance;
  final Member member;
  final Activity activity;

  @override
  List<Object?> get props => [attendance, member, activity];
}
