import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/attendance/data/models/attendance_model.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';

part 'member_activity_model.g.dart';

/// A row returned by the `member_activities()` function.
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class MemberActivityModel extends Equatable {
  const MemberActivityModel({
    required this.id,
    required this.name,
    required this.typeName,
    required this.date,
    this.endDate,
    required this.points,
    this.canceledAt,
    this.attendances = const [],
    this.pollId,
    this.pollDeadline,
    this.pollAnswered = false,
  });

  factory MemberActivityModel.fromJson(Map<String, dynamic> json) => _$MemberActivityModelFromJson(json);

  final String id;
  final String name;
  final String typeName;
  final DateTime date;
  final DateTime? endDate;
  final int points;
  final DateTime? canceledAt;

  @JsonKey(defaultValue: <AttendanceModel>[])
  final List<AttendanceModel> attendances;

  // REQ-052
  final String? pollId;
  final DateTime? pollDeadline;

  // REQ-090
  @JsonKey(defaultValue: false)
  final bool pollAnswered;

  /// The function returns neither the club nor the activity type id: the
  /// member's screens do not use them.
  // REQ-018
  // REQ-022
  MemberActivity toEntity() => MemberActivity(
    activity: Activity(
      id: id,
      clubId: '',
      activityTypeId: '',
      typeName: typeName,
      name: name,
      startDate: date,
      endDate: endDate ?? date,
      points: points,
      canceledAt: canceledAt,
    ),
    attendances: [for (final attendance in attendances) attendance.toEntity()],
    poll: _poll(),
    pollAnswered: pollAnswered,
  );

  // REQ-052
  ActivityPoll? _poll() {
    final pollId = this.pollId;
    final pollDeadline = this.pollDeadline;
    if (pollId == null || pollDeadline == null) return null;
    return ActivityPoll(id: pollId, activityId: id, deadline: pollDeadline.toUtc());
  }

  @override
  List<Object?> get props => [
    id,
    name,
    typeName,
    date,
    endDate,
    points,
    canceledAt,
    attendances,
    pollId,
    pollDeadline,
    pollAnswered,
  ];
}
