import 'package:equatable/equatable.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';

/// The pending attendances of one activity.
// REQ-034
class PendingAttendanceGroup extends Equatable {
  const PendingAttendanceGroup({required this.activity, required this.attendances});

  final Activity activity;
  final List<PendingAttendance> attendances;

  /// The number shown for the group.
  // REQ-034
  int get count => attendances.length;

  @override
  List<Object?> get props => [activity, attendances];
}
