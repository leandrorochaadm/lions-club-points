// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'poll_result_entry_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PollResultEntryModel _$PollResultEntryModelFromJson(
  Map<String, dynamic> json,
) => PollResultEntryModel(
  memberId: json['member_id'] as String,
  fullName: json['full_name'] as String,
  guestCount: (json['guest_count'] as num?)?.toInt(),
  choices: (json['choices'] as Map<String, dynamic>?)?.map(
    (k, e) => MapEntry(k, e as String),
  ),
  whatsApp: json['whatsapp'] as String?,
);
