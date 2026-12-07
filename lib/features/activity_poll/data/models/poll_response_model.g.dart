// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'poll_response_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

PollResponseModel _$PollResponseModelFromJson(Map<String, dynamic> json) =>
    PollResponseModel(
      memberId: json['member_id'] as String,
      guestCount: (json['guest_count'] as num).toInt(),
      choices: Map<String, String>.from(json['choices'] as Map),
    );
