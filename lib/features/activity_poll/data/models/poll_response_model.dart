import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';

part 'poll_response_model.g.dart';

/// A `my_poll_response` row.
// REQ-062
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class PollResponseModel extends Equatable {
  const PollResponseModel({required this.memberId, required this.guestCount, required this.choices});

  factory PollResponseModel.fromJson(Map<String, dynamic> json) => _$PollResponseModelFromJson(json);

  final String memberId;
  final int guestCount;

  /// Choice of each day, both as sent by the server (`yyyy-MM-dd`).
  final Map<String, String> choices;

  @override
  List<Object?> get props => [memberId, guestCount, choices];

  /// Throws a [FormatException] for an unknown choice.
  PollResponse toEntity() => PollResponse(
    memberId: memberId,
    choices: {for (final MapEntry(:key, :value) in choices.entries) _day(key): PollChoice.fromApi(value)},
    guestCount: guestCount,
  );

  /// Local day without time of day or time zone conversion.
  static DateTime _day(String value) {
    final [year, month, day] = value.split('-').map(int.parse).toList();
    return DateTime(year, month, day);
  }
}
