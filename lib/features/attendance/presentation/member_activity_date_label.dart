import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';

// REQ-018: a single-day activity shows one date; a longer one shows the range.
String memberActivityDateLabel(Activity activity) => activity.days.length <= 1
    ? Fmt.dayMonth(activity.startDate)
    : S.activityDateRange(Fmt.dayMonth(activity.startDate), Fmt.dayMonth(activity.endDate));
