import 'package:equatable/equatable.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';

/// The attendance of a member in one day of an activity.
// REQ-022
class Attendance extends Equatable {
  const Attendance({
    required this.id,
    required this.activityId,
    required this.memberId,
    required this.day,
    required this.status,
    this.activityName,
    this.points,
    this.createdAt,
  });

  final String id;
  final String activityId;
  final String memberId;

  /// Date only, without time.
  final DateTime day;
  final AttendanceStatus status;

  /// Name of the activity; null when read along with the activity itself.
  // REQ-027
  final String? activityName;

  /// Points of the activity; null when read along with the activity itself.
  // REQ-027
  final int? points;

  /// UTC instant the attendance was marked; null when the source does not send it.
  // REQ-083
  final DateTime? createdAt;

  /// Only a pending attendance may be undone by the member.
  // REQ-023
  bool get canBeUndone => status == AttendanceStatus.pending;

  @override
  List<Object?> get props => [id, activityId, memberId, day, status, activityName, points, createdAt];
}
