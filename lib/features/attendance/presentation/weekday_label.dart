import 'package:lions_club_points/core/strings.dart';

/// Name of the weekday of [day] as shown on screen.
// REQ-091
String weekdayLabel(DateTime day) => switch (day.weekday) {
  DateTime.monday => S.weekdayMonday,
  DateTime.tuesday => S.weekdayTuesday,
  DateTime.wednesday => S.weekdayWednesday,
  DateTime.thursday => S.weekdayThursday,
  DateTime.friday => S.weekdayFriday,
  DateTime.saturday => S.weekdaySaturday,
  DateTime.sunday => S.weekdaySunday,
  _ => throw StateError('Unknown weekday: ${day.weekday}'),
};
