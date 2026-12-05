import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/pages/ranking_page.dart';

/// Ranking tab of the member: the current year ranking of their club, with the You card.
// REQ-088
class MemberRankingPage extends ConsumerWidget {
  const MemberRankingPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(myMemberAccessProvider);
    final year = ref.watch(currentLionsYearProvider);
    final slug = access.value?.clubSlug;

    if (slug != null) {
      return KeyedSubtree(
        key: MemberRankingKeys.page,
        child: PublicRankingPage(slug: slug, year: year),
      );
    }

    return AppScaffold(
      title: S.memberTabRanking,
      showBack: false,
      body: AsyncView(
        value: access,
        onRetry: () => ref.invalidate(myMemberAccessProvider),
        data: (_) => const EmptyView(
          key: MemberRankingKeys.noAccess,
          icon: Icons.person_off_outlined, // ui-lint: ignore UI029 same icon as the member home
          title: S.memberHomeNoAccessTitle,
          hint: S.memberHomeNoAccessHint,
        ),
      ),
    );
  }
}
