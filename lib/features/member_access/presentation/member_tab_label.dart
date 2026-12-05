import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/member_access/presentation/member_tab.dart';

extension MemberTabLabel on MemberTab {
  String get label => switch (this) {
    MemberTab.ranking => S.memberTabRanking,
    MemberTab.attendance => S.memberTabAttendance,
    MemberTab.statement => S.memberTabStatement,
    MemberTab.profile => S.memberTabProfile,
  };
}
