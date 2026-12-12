import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/widgets/member_club_view.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/statement_page.dart';

/// Statement of a member opened from the Ranking tab of the member: the same public statement of the
/// ranking, in the year chosen there.
// REQ-088
class MemberRankingStatementPage extends ConsumerWidget {
  const MemberRankingStatementPage({required this.memberId, this.year, super.key});

  final String memberId;

  /// Year of the ranking it was opened from. Without it, the current year.
  final LionsYear? year;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final LionsYear selectedYear = year ?? ref.watch(currentLionsYearProvider);
    return MemberClubView(
      builder: (slug) => StatementPage.public(slug: slug, year: selectedYear, memberId: memberId),
    );
  }
}
