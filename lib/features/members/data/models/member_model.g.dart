// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'member_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MemberModel _$MemberModelFromJson(Map<String, dynamic> json) => MemberModel(
  id: json['id'] as String,
  clubId: json['club_id'] as String,
  firstName: json['first_name'] as String,
  lastName: json['last_name'] as String,
  active: json['active'] as bool,
);

Map<String, dynamic> _$MemberModelToJson(MemberModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'club_id': instance.clubId,
      'first_name': instance.firstName,
      'last_name': instance.lastName,
      'active': instance.active,
    };
