import 'package:equatable/equatable.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';

/// Answer of a member to the poll of an activity.
// REQ-062
class PollResponse extends Equatable {
  const PollResponse({required this.memberId, required this.choices, required this.guestCount});

  final String memberId;

  /// Choice of each day; the key is the day without time of day.
  final Map<DateTime, PollChoice> choices;

  /// REQ-062: people the member takes along.
  final int guestCount;

  /// REQ-062: going on at least one day.
  bool get isGoing => choices.containsValue(PollChoice.going);

  /// REQ-062: the member plus the guests, or nobody when not going.
  int get peopleCount => isGoing ? 1 + guestCount : 0;

  @override
  List<Object?> get props => [memberId, choices, guestCount];
}
