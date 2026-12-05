import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/activities/data/models/activity_model.dart';
import 'package:lions_club_points/features/attendance/data/models/attendance_model.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/members/data/models/member_model.dart';

part 'pending_attendance_model.g.dart';

/// A row of the `attendance` table with its member and activity embedded.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class PendingAttendanceModel extends Equatable {
  const PendingAttendanceModel({
    required this.id,
    required this.activityId,
    required this.memberId,
    required this.day,
    required this.status,
    required this.member,
    required this.activity,
    this.createdAt,
  });

  factory PendingAttendanceModel.fromJson(Map<String, dynamic> json) => _$PendingAttendanceModelFromJson(json);

  final String id;
  final String activityId;
  final String memberId;
  final DateTime day;

  @JsonKey(fromJson: AttendanceStatus.fromApi)
  final AttendanceStatus status;

  /// UTC instant the attendance was marked.
  // REQ-083
  @JsonKey(fromJson: utcInstantOrNull)
  final DateTime? createdAt;

  /// The embedded `member:member_id(...)` relation.
  final Map<String, dynamic> member;

  /// The embedded `activity:activity_id(...)` relation.
  final Map<String, dynamic> activity;

  // REQ-034
  PendingAttendance toEntity() => PendingAttendance(
    attendance: Attendance(
      id: id,
      activityId: activityId,
      memberId: memberId,
      day: day,
      status: status,
      createdAt: createdAt,
    ),
    member: MemberModel.fromJson(member).toEntity(),
    activity: ActivityModel.fromJson(activity).toEntity(),
  );

  @override
  List<Object?> get props => [id, activityId, memberId, day, status, createdAt, member, activity];
}
