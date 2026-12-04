// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'member_activity_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberActivityModel _$MemberActivityModelFromJson(Map<String, dynamic> json) => MemberActivityModel(
  id: json['id'] as String,
  name: json['name'] as String,
  typeName: json['type_name'] as String,
  date: DateTime.parse(json['date'] as String),
  endDate: json['end_date'] == null ? null : DateTime.parse(json['end_date'] as String),
  points: (json['points'] as num).toInt(),
  canceledAt: json['canceled_at'] == null ? null : DateTime.parse(json['canceled_at'] as String),
  attendances:
      (json['attendances'] as List<dynamic>?)
          ?.map((e) => AttendanceModel.fromJson(e as Map<String, dynamic>))
          .toList() ??
      [],
);
