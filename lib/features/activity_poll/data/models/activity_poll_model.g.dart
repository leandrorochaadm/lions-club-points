// GENERATED CODE - DO NOT MODIFY BY HAND

// dart format width=120

part of 'activity_poll_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

ActivityPollModel _$ActivityPollModelFromJson(Map<String, dynamic> json) =>
    ActivityPollModel(
      id: json['id'] as String,
      activityId: json['activity_id'] as String,
      deadline: DateTime.parse(json['deadline'] as String),
    );
