import 'package:equatable/equatable.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

/// Answers of the poll of an activity, as the board sees them.
// REQ-067
class PollResult extends Equatable {
  const PollResult({required this.days, required this.entries});

  /// Every day of the activity, without time of day.
  final List<DateTime> days;

  final List<PollResultEntry> entries;

  /// REQ-067: people of the whole event, counted once: who goes on any day plus the guests of each one.
  /// There is no count per day.
  int get totalPeople => entries.fold(0, (total, entry) => total + (entry.response?.peopleCount ?? 0));

  /// REQ-067: who is going on [day], in alphabetical order.
  List<PollResultEntry> goingOn(DateTime day) => _choosing(PollChoice.going, day);

  /// REQ-067: who is not going on [day], in alphabetical order.
  List<PollResultEntry> notGoingOn(DateTime day) => _choosing(PollChoice.notGoing, day);

  /// REQ-068: who has not answered yet, in alphabetical order.
  List<PollResultEntry> get withoutResponse => _sorted([
    for (final entry in entries)
      if (entry.response == null) entry,
  ]);

  /// REQ-068: every member has answered.
  bool get allResponded => entries.every((entry) => entry.response != null);

  /// REQ-085: what the member answered for [day], including an answer the board marked (REQ-069); `null` when the
  /// member did not answer for that day or is not in the result.
  PollChoice? choiceOf({required String memberId, required DateTime day}) {
    final dayOnly = DateTime(day.year, day.month, day.day);
    for (final entry in entries) {
      if (entry.memberId == memberId) return entry.response?.choices[dayOnly];
    }
    return null;
  }

  List<PollResultEntry> _choosing(PollChoice choice, DateTime day) => _sorted([
    for (final entry in entries)
      if (entry.response?.choices[day] == choice) entry,
  ]);

  static List<PollResultEntry> _sorted(List<PollResultEntry> chosen) =>
      chosen..sort((a, b) => Member.comparableNameOf(a.fullName).compareTo(Member.comparableNameOf(b.fullName)));

  @override
  List<Object?> get props => [days, entries];
}
