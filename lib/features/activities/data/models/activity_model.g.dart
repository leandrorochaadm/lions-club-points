// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ActivityTypeModel _$ActivityTypeModelFromJson(Map<String, dynamic> json) =>
    ActivityTypeModel(
      id: json['id'] as String,
      clubId: json['club_id'] as String,
      name: json['name'] as String,
      defaultPoints: (json['default_points'] as num).toInt(),
      archivedAt: json['archived_at'] == null
          ? null
          : DateTime.parse(json['archived_at'] as String),
    );

Map<String, dynamic> _$ActivityTypeModelToJson(ActivityTypeModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'club_id': instance.clubId,
      'name': instance.name,
      'default_points': instance.defaultPoints,
      'archived_at': instance.archivedAt?.toIso8601String(),
    };

ActivityModel _$ActivityModelFromJson(Map<String, dynamic> json) =>
    ActivityModel(
      id: json['id'] as String,
      clubId: json['club_id'] as String,
      activityTypeId: json['activity_type_id'] as String,
      name: json['name'] as String,
      date: DateTime.parse(json['date'] as String),
      points: (json['points'] as num).toInt(),
      canceledAt: json['canceled_at'] == null
          ? null
          : DateTime.parse(json['canceled_at'] as String),
      activityType: json['activity_type'] as Map<String, dynamic>?,
      attendance: (json['attendance'] as List<dynamic>?)
          ?.map((e) => e as Map<String, dynamic>)
          .toList(),
    );

Map<String, dynamic> _$ActivityModelToJson(ActivityModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'club_id': instance.clubId,
      'activity_type_id': instance.activityTypeId,
      'name': instance.name,
      'date': instance.date.toIso8601String(),
      'points': instance.points,
      'canceled_at': instance.canceledAt?.toIso8601String(),
      'activity_type': instance.activityType,
      'attendance': instance.attendance,
    };
