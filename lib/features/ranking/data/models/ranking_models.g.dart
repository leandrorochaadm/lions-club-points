// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'ranking_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberScoreModel _$MemberScoreModelFromJson(Map<String, dynamic> json) =>
    MemberScoreModel(
      memberId: json['member_id'] as String,
      fullName: json['full_name'] as String,
      points: (json['points'] as num).toInt(),
      participations: (json['participations'] as num).toInt(),
      position: (json['rank_position'] as num?)?.toInt(),
    );

Map<String, dynamic> _$MemberScoreModelToJson(MemberScoreModel instance) =>
    <String, dynamic>{
      'member_id': instance.memberId,
      'full_name': instance.fullName,
      'points': instance.points,
      'participations': instance.participations,
      'rank_position': instance.position,
    };

StatementEntryModel _$StatementEntryModelFromJson(Map<String, dynamic> json) =>
    StatementEntryModel(
      entryDate: DateTime.parse(json['entry_date'] as String),
      label: json['label'] as String,
      points: (json['points'] as num).toInt(),
      note: json['note'] as String?,
      cause: json['cause'] as String?,
    );

Map<String, dynamic> _$StatementEntryModelToJson(
  StatementEntryModel instance,
) => <String, dynamic>{
  'entry_date': instance.entryDate.toIso8601String(),
  'label': instance.label,
  'note': instance.note,
  'cause': instance.cause,
  'points': instance.points,
};

PointsTableRowModel _$PointsTableRowModelFromJson(Map<String, dynamic> json) =>
    PointsTableRowModel(
      name: json['name'] as String,
      points: (json['points'] as num).toInt(),
      description: json['description'] as String?,
    );

Map<String, dynamic> _$PointsTableRowModelToJson(
  PointsTableRowModel instance,
) => <String, dynamic>{
  'name': instance.name,
  'description': instance.description,
  'points': instance.points,
};

YearStatusModel _$YearStatusModelFromJson(Map<String, dynamic> json) =>
    YearStatusModel(
      closedAt: json['closed_at'] == null
          ? null
          : DateTime.parse(json['closed_at'] as String),
      reopenedAt: json['reopened_at'] == null
          ? null
          : DateTime.parse(json['reopened_at'] as String),
    );

Map<String, dynamic> _$YearStatusModelToJson(YearStatusModel instance) =>
    <String, dynamic>{
      'closed_at': instance.closedAt?.toIso8601String(),
      'reopened_at': instance.reopenedAt?.toIso8601String(),
    };
