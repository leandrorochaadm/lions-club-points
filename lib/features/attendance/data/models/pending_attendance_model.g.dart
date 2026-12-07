// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'pending_attendance_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PendingAttendanceModel _$PendingAttendanceModelFromJson(
  Map<String, dynamic> json,
) => PendingAttendanceModel(
  id: json['id'] as String,
  activityId: json['activity_id'] as String,
  memberId: json['member_id'] as String,
  day: DateTime.parse(json['day'] as String),
  status: AttendanceStatus.fromApi(json['status'] as String),
  member: json['member'] as Map<String, dynamic>,
  activity: json['activity'] as Map<String, dynamic>,
  createdAt: utcInstantOrNull(json['created_at'] as String?),
);
