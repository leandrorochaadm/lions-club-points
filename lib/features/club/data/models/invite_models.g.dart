// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'invite_models.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

InvitePreviewModel _$InvitePreviewModelFromJson(Map<String, dynamic> json) =>
    InvitePreviewModel(
      status: json['status'] as String,
      kind: json['kind'] as String?,
      role: json['role'] as String?,
      clubName: json['club_name'] as String?,
      clubId: json['club_id'] as String?,
    );

PartnerInviteModel _$PartnerInviteModelFromJson(Map<String, dynamic> json) =>
    PartnerInviteModel(
      code: json['code'] as String,
      role: json['role'] as String,
      expiresAt: json['expires_at'] == null
          ? null
          : DateTime.parse(json['expires_at'] as String),
      claimedAt: json['claimed_at'] == null
          ? null
          : DateTime.parse(json['claimed_at'] as String),
    );
