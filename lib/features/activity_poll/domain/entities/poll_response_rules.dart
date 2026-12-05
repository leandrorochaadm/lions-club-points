import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';

/// Rules a poll answer must follow before it is saved.
// REQ-062, REQ-064
abstract final class PollResponseRules {
  // REQ-062: zero or more guests, with no upper limit
  static const int minGuestCount = 0;

  /// Why the answer is refused, or `null` when it is valid.
  // REQ-062, REQ-064
  static PollAnswerError? check({
    required Activity activity,
    required Map<DateTime, PollChoice?> choices,
    int? guestCount,
  }) {
    final chosen = byDay(choices);
    final days = {for (final day in activity.days) _dayOf(day)};

    // Every day of the activity needs a choice, and no other day is accepted: one answer per day, one guest count for
    // the whole activity (REQ-064).
    if (chosen.length != days.length || days.any((day) => chosen[day] == null)) {
      return PollAnswerError.choiceMissing;
    }

    // The number of guests is only asked when going on some day.
    if (chosen.containsValue(PollChoice.going) && (guestCount == null || guestCount < minGuestCount)) {
      return PollAnswerError.guestCountMissing;
    }
    return null;
  }

  /// [choices] keyed by the day without time of day.
  static Map<DateTime, T> byDay<T>(Map<DateTime, T> choices) => {
    for (final MapEntry(:key, :value) in choices.entries) _dayOf(key): value,
  };

  static DateTime _dayOf(DateTime date) => DateTime(date.year, date.month, date.day);
}
