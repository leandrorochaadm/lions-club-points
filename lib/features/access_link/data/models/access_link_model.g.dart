// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'access_link_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AccessLinkModel _$AccessLinkModelFromJson(Map<String, dynamic> json) =>
    AccessLinkModel(
      id: json['id'] as String,
      clubId: json['club_id'] as String,
      memberId: json['member_id'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
      usedAt: json['used_at'] == null
          ? null
          : DateTime.parse(json['used_at'] as String),
      usedWhatsApp: json['used_whatsapp'] as String?,
      revokedAt: json['revoked_at'] == null
          ? null
          : DateTime.parse(json['revoked_at'] as String),
    );
