// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'member_access_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberAccessModel _$MemberAccessModelFromJson(Map<String, dynamic> json) =>
    MemberAccessModel(
      id: json['id'] as String,
      clubId: json['club_id'] as String,
      memberId: json['member_id'] as String,
      whatsApp: json['whatsapp'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      clubName: json['club_name'] as String?,
      clubSlug: json['club_slug'] as String?,
      memberName: json['member_name'] as String?,
      clubTimeZone: json['club_time_zone'] as String?,
    );
