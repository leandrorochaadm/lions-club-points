import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';

part 'attendance_model.g.dart';

/// An item of the `attendances` column returned by `member_activities()`.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class AttendanceModel extends Equatable {
  const AttendanceModel({
    required this.id,
    required this.activityId,
    required this.memberId,
    required this.day,
    required this.status,
  });

  factory AttendanceModel.fromJson(Map<String, dynamic> json) => _$AttendanceModelFromJson(json);

  final String id;
  final String activityId;
  final String memberId;
  final DateTime day;

  @JsonKey(fromJson: AttendanceStatus.fromApi)
  final AttendanceStatus status;

  // REQ-022
  Attendance toEntity() => Attendance(id: id, activityId: activityId, memberId: memberId, day: day, status: status);

  @override
  List<Object?> get props => [id, activityId, memberId, day, status];
}
