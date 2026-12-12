import 'package:flutter/widgets.dart';
import 'package:lions_club_points/features/member_access/presentation/widgets/member_club_view.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/points_table_page.dart';

/// Points table opened from the Ranking tab of the member: the same public table of their club.
// REQ-088
class MemberRankingPointsTablePage extends StatelessWidget {
  const MemberRankingPointsTablePage({super.key});

  @override
  Widget build(BuildContext context) => MemberClubView(builder: (slug) => PointsTablePage.public(slug: slug));
}
