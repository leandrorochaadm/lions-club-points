import 'package:flutter/foundation.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_filter.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';

/// Keys of the screen with the activities of the member's club.
abstract final class MemberActivitiesKeys {
  static const Key page = Key('member-activities-page');
  static const Key list = Key('member-activities-list');
  static const Key empty = Key('member-activities-empty');
  static const Key myAttendances = Key('member-activities-my-attendances');
  static Key tile(String activityId) => Key('member-activities-tile-$activityId');

  // REQ-091
  static Key card(String activityId) => Key('member-activities-card-$activityId');
  static Key dateLine(String activityId) => Key('member-activities-date-line-$activityId');
  static Key opensOnDayNotice(String activityId, DateTime day) =>
      Key('member-activities-opens-on-day-$activityId-${_date(day)}');

  static Key day(String activityId, DateTime day) => Key('member-activities-day-$activityId-${_date(day)}');
  static Key markButton(String activityId, DateTime day) => Key('member-activities-mark-$activityId-${_date(day)}');
  static Key status(String activityId, DateTime day) => Key('member-activities-status-$activityId-${_date(day)}');

  static Key undoButton(String activityId, DateTime day) => Key('member-activities-undo-$activityId-${_date(day)}');

  static Key rejectedNotice(String activityId, DateTime day) =>
      Key('member-activities-rejected-$activityId-${_date(day)}');

  // REQ-052
  static Key pollDeadline(String activityId) => Key('member-activities-poll-deadline-$activityId');
  static Key answerPollButton(String activityId) => Key('member-activities-answer-poll-$activityId');

  // REQ-066
  static Key canceledBadge(String activityId) => Key('member-activities-canceled-$activityId');

  /// Year, month and day only, so the time of day never changes a key.
  static String _date(DateTime day) =>
      '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
}

/// Keys of the screen with the attendances of the signed-in member.
abstract final class MyAttendancesKeys {
  static const Key page = Key('my-attendances-page');
  static const Key list = Key('my-attendances-list');
  static const Key empty = Key('my-attendances-empty');
  static const Key seeMore = Key('my-attendances-see-more');
  static const Key filterBar = Key('my-attendances-filter-bar');
  static const Key emptyInFilter = Key('my-attendances-empty-in-filter');
  static Key filter(AttendanceFilter filter) => Key('my-attendances-filter-${filter.name}');
  static Key item(String attendanceId) => Key('my-attendances-item-$attendanceId');
  static Key date(String attendanceId) => Key('my-attendances-date-$attendanceId');
  static Key points(String attendanceId) => Key('my-attendances-points-$attendanceId');
  static Key undoButton(String attendanceId) => Key('my-attendances-undo-$attendanceId');
}

/// Keys of the strip with the two parts of the Presença tab.
// REQ-088
abstract final class AttendanceTabKeys {
  static const Key bar = Key('attendance-tab-bar');

  /// The chosen part, which is not a button.
  static const Key selected = Key('attendance-tab-selected');

  static Key option(AttendanceTab tab) => switch (tab) {
    AttendanceTab.mark => const Key('attendance-tab-mark'),
    // The same key of the former app bar icon, which keeps the protected tests of REQ-027 tapping it.
    AttendanceTab.mine => MemberActivitiesKeys.myAttendances,
  };
}
