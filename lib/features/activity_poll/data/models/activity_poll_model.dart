import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';

part 'activity_poll_model.g.dart';

/// An `activity_poll` row.
@JsonSerializable(createToJson: false)
class ActivityPollModel extends Equatable {
  const ActivityPollModel({required this.id, required this.activityId, required this.deadline});

  factory ActivityPollModel.fromJson(Map<String, dynamic> json) => _$ActivityPollModelFromJson(json);

  final String id;

  @JsonKey(name: 'activity_id')
  final String activityId;

  final DateTime deadline;

  @override
  List<Object?> get props => [id, activityId, deadline];

  ActivityPoll toEntity() => ActivityPoll(id: id, activityId: activityId, deadline: deadline.toUtc());
}
