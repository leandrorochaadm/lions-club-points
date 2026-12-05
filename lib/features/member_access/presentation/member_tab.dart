import 'package:lions_club_points/core/routing/app_routes.dart';

/// Tabs of the member bar, declared in the order they are shown.
// REQ-088
enum MemberTab {
  ranking,
  attendance,
  statement,
  profile;

  /// Tab marked on [path]; anything unknown belongs to the statement, the member home.
  static MemberTab fromLocation(String path) {
    final section = _section(path);
    if (section == null) return statement;
    if (section == _section(Routes.memberRanking)) return ranking;
    if (section == _section(Routes.memberActivities) || section == _section(Routes.myAttendances)) return attendance;
    if (section == _section(Routes.memberProfile)) return profile; // REQ-089
    return statement;
  }

  /// Root address of the tab.
  String get location => switch (this) {
    ranking => Routes.memberRanking,
    attendance => Routes.memberActivities,
    statement => Routes.memberHome,
    profile => Routes.memberProfile, // REQ-089
  };

  static String? _section(String path) => Uri.parse(path).pathSegments.elementAtOrNull(1);
}
