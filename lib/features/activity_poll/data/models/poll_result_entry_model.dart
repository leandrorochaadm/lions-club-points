import 'package:equatable/equatable.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';

part 'poll_result_entry_model.g.dart';

/// An `activity_poll_result` row.
// REQ-067, REQ-068
@JsonSerializable(fieldRename: FieldRename.snake, createToJson: false)
class PollResultEntryModel extends Equatable {
  const PollResultEntryModel({
    required this.memberId,
    required this.fullName,
    required this.guestCount,
    required this.choices,
    this.whatsApp,
  });

  factory PollResultEntryModel.fromJson(Map<String, dynamic> json) => _$PollResultEntryModelFromJson(json);

  final String memberId;
  final String fullName;

  /// `null` when the member has not answered.
  final int? guestCount;

  /// Choice of each day, both as sent by the server (`yyyy-MM-dd`); `null` when the member has not answered.
  final Map<String, String>? choices;

  /// REQ-068: WhatsApp of the member's Access; `null` when the member has no Access.
  @JsonKey(name: 'whatsapp')
  final String? whatsApp;

  @override
  List<Object?> get props => [memberId, fullName, guestCount, choices, whatsApp];

  /// Throws a [FormatException] for an unknown choice.
  PollResultEntry toEntity() {
    final choices = this.choices;
    return PollResultEntry(
      memberId: memberId,
      fullName: fullName,
      response: choices == null
          ? null
          : PollResponse(
              memberId: memberId,
              choices: {for (final MapEntry(:key, :value) in choices.entries) _day(key): PollChoice.fromApi(value)},
              guestCount: guestCount ?? 0,
            ),
      whatsApp: whatsApp,
    );
  }

  /// Local day without time of day or time zone conversion.
  static DateTime _day(String value) {
    final [year, month, day] = value.split('-').map(int.parse).toList();
    return DateTime(year, month, day);
  }
}
