import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

extension ActivityPollDeadlineLabel on ActivityPoll {
  /// The deadline on the clock of the club, never on the device one.
  // REQ-052
  String deadlineLabel(ClubTimeZone timeZone) => Fmt.dateTime(timeZone.localDateTimeOf(deadline));
}
