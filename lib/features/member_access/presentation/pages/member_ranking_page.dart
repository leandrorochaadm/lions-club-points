import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/widgets/member_club_view.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/ranking_page.dart';

/// Ranking tab of the member: the ranking of their club, with the You card.
// REQ-088
class MemberRankingPage extends ConsumerWidget {
  const MemberRankingPage({this.year, super.key});

  /// Year chosen in the year filter. Without it, the current year.
  final LionsYear? year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LionsYear selectedYear = year ?? ref.watch(currentLionsYearProvider);
    return MemberClubView(
      title: S.memberTabRanking,
      showBack: false,
      builder: (slug) => KeyedSubtree(
        key: MemberRankingKeys.page,
        // REQ-088: the year filter, the points table and the statement stay inside the tab, with the bar.
        child: PublicRankingPage(slug: slug, year: selectedYear, links: const RankingLinks.member()),
      ),
    );
  }
}
