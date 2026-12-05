import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/sign_out.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/widgets/member_shell.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/widgets/statement_view.dart';
import 'package:tekton_core/tekton_core.dart' show AppIconButton, AppIcons, StaggeredEntrance;

/// Home screen of the signed-in member: their own statement of the current year.
// REQ-001
class MemberHomePage extends ConsumerWidget {
  const MemberHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(myMemberAccessProvider);
    final slug = access.value?.clubSlug;

    return AppScaffold(
      key: MemberHomeKeys.page,
      title: access.value?.clubName ?? '',
      showBack: false,
      // REQ-088: inside the `MemberShell` the bar already leads to Ranking, Presença and Perfil (which has "Sair");
      // repeating the icons is what the 50+ audience rule says to cut.
      actions: MemberShell.isAround(context)
          ? null
          : [
              // REQ-076: the current year ranking of the member's club, where the You card shows their position.
              AppIconButton(
                key: MemberHomeKeys.ranking,
                icon: AppIcons.ranking.regular,
                tooltip: S.rankingTitle,
                onPressed: slug == null
                    ? null
                    : () => context.push(Routes.toPublicRanking(slug, LionsYear.fromDate(ref.read(nowProvider)).label)),
              ),
              // REQ-018
              IconButton(
                key: MemberHomeKeys.activities,
                icon: const Icon(Icons.event_available_outlined),
                tooltip: S.memberActivitiesTitle,
                onPressed: () => context.go(Routes.memberActivities),
              ),
              // REQ-027
              IconButton(
                key: MemberHomeKeys.myAttendances,
                icon: const Icon(Icons.fact_check_outlined),
                tooltip: S.myAttendancesTitle,
                onPressed: () => context.go(Routes.myAttendances),
              ),
              // REQ-033
              IconButton(
                key: MemberHomeKeys.myAccess,
                icon: const Icon(Icons.manage_accounts_outlined),
                tooltip: S.myAccessTitle,
                onPressed: () => context.go(Routes.myAccess),
              ),
              const SignOutButton(),
            ],
      body: AsyncView(
        value: access,
        onRetry: () => ref.invalidate(myMemberAccessProvider),
        data: (access) {
          final slug = access?.clubSlug;
          if (access == null || slug == null) {
            return const EmptyView(
              key: MemberHomeKeys.noAccess,
              icon: Icons.person_off_outlined,
              title: S.memberHomeNoAccessTitle,
              hint: S.memberHomeNoAccessHint,
            );
          }
          return _MemberStatement(slug: slug, memberId: access.memberId);
        },
      ),
    );
  }
}

class _MemberStatement extends ConsumerWidget {
  const _MemberStatement({required this.slug, required this.memberId});

  final String slug;
  final String memberId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = publicMemberStatementProvider(slug, LionsYear.fromDate(ref.watch(nowProvider)), memberId);

    return AsyncView(
      value: ref.watch(provider),
      onRetry: () => ref.invalidate(provider),
      data: (statement) => StaggeredEntrance(index: 0, enabled: true, child: StatementView(statement: statement)),
    );
  }
}
