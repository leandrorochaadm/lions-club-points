import 'package:lions_club_points/core/routing/app_routes.dart';

/// Parts of the Presença tab of the member bar, declared in the order they are shown.
// REQ-088
enum AttendanceTab {
  mark,
  mine;

  /// Address of the part.
  String get location => switch (this) {
    mark => Routes.memberActivities,
    mine => Routes.myAttendances,
  };
}
