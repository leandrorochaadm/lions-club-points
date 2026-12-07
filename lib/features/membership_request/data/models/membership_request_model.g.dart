// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'membership_request_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MembershipRequestModel _$MembershipRequestModelFromJson(
  Map<String, dynamic> json,
) => MembershipRequestModel(
  id: json['id'] as String,
  clubId: json['club_id'] as String,
  fullName: json['full_name'] as String,
  whatsApp: json['whatsapp'] as String,
  status: MembershipRequestStatus.fromApi(json['status'] as String),
  createdAt: DateTime.parse(json['created_at'] as String),
  decidedAt: json['decided_at'] == null
      ? null
      : DateTime.parse(json['decided_at'] as String),
  clubName: json['club_name'] as String?,
);
