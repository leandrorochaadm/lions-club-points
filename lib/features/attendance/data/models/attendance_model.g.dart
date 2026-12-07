// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'attendance_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AttendanceModel _$AttendanceModelFromJson(Map<String, dynamic> json) =>
    AttendanceModel(
      id: json['id'] as String,
      activityId: json['activity_id'] as String,
      memberId: json['member_id'] as String,
      day: DateTime.parse(json['day'] as String),
      status: AttendanceStatus.fromApi(json['status'] as String),
      activityName: json['activity_name'] as String?,
      points: (json['points'] as num?)?.toInt(),
      createdAt: utcInstantOrNull(json['created_at'] as String?),
    );
