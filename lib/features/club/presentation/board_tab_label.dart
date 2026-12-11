import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/club/presentation/board_tab.dart';

// REQ-105
extension BoardTabLabel on BoardTab {
  String get label => switch (this) {
    BoardTab.pendingApprovals => S.boardTabPendingApprovals,
    BoardTab.activities => S.boardTabActivities,
    BoardTab.members => S.boardTabMembers,
    BoardTab.ranking => S.boardTabRanking,
    BoardTab.profile => S.boardTabProfile,
  };
}
