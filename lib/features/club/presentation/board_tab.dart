import 'package:lions_club_points/core/routing/app_routes.dart';

/// Tabs of the board bar, declared in the order they are shown.
// REQ-105
enum BoardTab {
  pendingApprovals,
  activities,
  members,
  ranking,
  profile;

  /// Tab marked on [path]: the screens opened from a tab keep it marked; anything else belongs to the ranking.
  static BoardTab fromLocation(String path) {
    final section = _section(path);
    if (section == null) return ranking;
    if (section == _section(Routes.pendingApprovals)) return pendingApprovals;
    if (section == _section(Routes.activities)) return activities;
    if (section == _section(Routes.members)) return members;
    // REQ-106: the screens of the profile items keep the Perfil tab marked.
    if (section == _section(Routes.boardProfile) ||
        section == _section(Routes.activityTypes) ||
        section == _section(Routes.accesses) ||
        section == _section(Routes.closeYear)) {
      return profile;
    }
    return ranking;
  }

  /// Root address of the tab.
  String get location => switch (this) {
    pendingApprovals => Routes.pendingApprovals,
    activities => Routes.activities,
    members => Routes.members,
    ranking => Routes.club,
    profile => Routes.boardProfile, // REQ-106
  };

  static String? _section(String path) => Uri.parse(path).pathSegments.elementAtOrNull(1);
}
