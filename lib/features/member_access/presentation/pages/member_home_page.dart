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
import 'package:tekton_core/tekton_core.dart'
    show AppIconButton, AppIcons, AppSpacing, GrainOverlay, MeshGradient, Reveal, ThemeContext;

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
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // REQ-088: inside the `MemberShell` the bar already leads to Ranking, Presença and Perfil (which has "Sair");
          // repeating the icons is what the 50+ audience rule says to cut. Outside it they sit below the app bar,
          // where they wrap instead of overflowing with large text.
          if (!MemberShell.isAround(context))
            Wrap(
              alignment: WrapAlignment.end,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.s4,
              children: [
                // REQ-076: the current year ranking of the member's club, where the You card shows their position.
                AppIconButton(
                  key: MemberHomeKeys.ranking,
                  icon: AppIcons.ranking.regular,
                  tooltip: S.rankingTitle,
                  onPressed: slug == null
                      ? null
                      : () =>
                            context.push(Routes.toPublicRanking(slug, LionsYear.fromDate(ref.read(nowProvider)).label)),
                ),
                // REQ-018
                AppIconButton(
                  key: MemberHomeKeys.activities,
                  icon: AppIcons.calendarCheck.regular,
                  tooltip: S.memberActivitiesTitle,
                  onPressed: () => context.go(Routes.memberActivities),
                ),
                // REQ-027
                AppIconButton(
                  key: MemberHomeKeys.myAttendances,
                  icon: AppIcons.userCheck.regular,
                  tooltip: S.myAttendancesTitle,
                  onPressed: () => context.go(Routes.myAttendances),
                ),
                // REQ-033
                AppIconButton(
                  key: MemberHomeKeys.myAccess,
                  icon: AppIcons.userSettings.regular,
                  tooltip: S.myAccessTitle,
                  onPressed: () => context.go(Routes.myAccess),
                ),
                const SignOutButton(),
              ],
            ),
          Expanded(
            child: AsyncView(
              value: access,
              onRetry: () => ref.invalidate(myMemberAccessProvider),
              data: (access) {
                final slug = access?.clubSlug;
                if (access == null || slug == null) {
                  return EmptyView(
                    key: MemberHomeKeys.noAccess,
                    icon: AppIcons.userRemove.regular,
                    title: S.memberHomeNoAccessTitle,
                    hint: S.memberHomeNoAccessHint,
                  );
                }
                return _MemberStatement(slug: slug, memberId: access.memberId, memberName: access.memberName);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberStatement extends ConsumerWidget {
  const _MemberStatement({required this.slug, required this.memberId, required this.memberName});

  final String slug;
  final String memberId;
  final String? memberName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = publicMemberStatementProvider(slug, LionsYear.fromDate(ref.watch(nowProvider)), memberId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MemberHomeHeader(memberName: memberName),
        Expanded(
          child: AsyncView(
            value: ref.watch(provider),
            onRetry: () => ref.invalidate(provider),
            data: (statement) => Reveal(
              id: 'member-home-statement',
              delay: context.motion.staggerInterval,
              child: StatementView(statement: statement),
            ),
          ),
        ),
      ],
    );
  }
}

/// Living top of the home, which greets the member by their first name.
// REQ-001
class _MemberHomeHeader extends StatelessWidget {
  const _MemberHomeHeader({required this.memberName});

  final String? memberName;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;

    return Reveal(
      id: 'member-home-header',
      child: MeshGradient(
        colors: [scheme.primaryContainer, scheme.secondaryContainer, scheme.surface],
        animate: !context.reduceMotion,
        child: GrainOverlay(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Text(
              S.memberHomeGreeting(memberName),
              style: context.text.headlineSmall?.copyWith(color: scheme.onPrimaryContainer),
            ),
          ),
        ),
      ),
    );
  }
}
