// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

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
      description: json['description'] as String?,
      archivedAt: json['archived_at'] == null
          ? null
          : DateTime.parse(json['archived_at'] as String),
      countsForStreak: json['counts_for_streak'] as bool? ?? false,
    );

Map<String, dynamic> _$ActivityTypeModelToJson(ActivityTypeModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'club_id': instance.clubId,
      'name': instance.name,
      'default_points': instance.defaultPoints,
      'description': instance.description,
      'archived_at': instance.archivedAt?.toIso8601String(),
      'counts_for_streak': instance.countsForStreak,
    };

GlobalCauseModel _$GlobalCauseModelFromJson(Map<String, dynamic> json) =>
    GlobalCauseModel(
      id: json['id'] as String,
      name: json['name'] as String,
      archivedAt: json['archived_at'] == null
          ? null
          : DateTime.parse(json['archived_at'] as String),
    );

Map<String, dynamic> _$GlobalCauseModelToJson(GlobalCauseModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'archived_at': instance.archivedAt?.toIso8601String(),
    };

ActivityModel _$ActivityModelFromJson(Map<String, dynamic> json) =>
    ActivityModel(
      id: json['id'] as String,
      clubId: json['club_id'] as String,
      activityTypeId: json['activity_type_id'] as String,
      name: json['name'] as String,
      date: DateTime.parse(json['date'] as String),
      endDate: json['end_date'] == null
          ? null
          : DateTime.parse(json['end_date'] as String),
      points: (json['points'] as num).toInt(),
      canceledAt: json['canceled_at'] == null
          ? null
          : DateTime.parse(json['canceled_at'] as String),
      note: json['note'] as String?,
      globalCauseId: json['global_cause_id'] as String?,
      activityType: json['activity_type'] as Map<String, dynamic>?,
      globalCause: json['global_cause'] as Map<String, dynamic>?,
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
      'end_date': instance.endDate?.toIso8601String(),
      'points': instance.points,
      'canceled_at': instance.canceledAt?.toIso8601String(),
      'note': instance.note,
      'global_cause_id': instance.globalCauseId,
      'activity_type': instance.activityType,
      'global_cause': instance.globalCause,
      'attendance': instance.attendance,
    };
