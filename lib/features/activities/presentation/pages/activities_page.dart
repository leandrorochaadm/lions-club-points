import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Atividades do ano leonístico.
class ActivitiesPage extends ConsumerWidget {
  const ActivitiesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider);
    final year = ref.watch(currentLionsYearProvider);

    return AppScaffold(
      title: S.activitiesTitle,
      actions: [
        IconButton(
          icon: const Icon(Icons.add),
          tooltip: S.newActivity,
          onPressed: () => context.go(Routes.newActivity),
        ),
      ],
      body: AsyncView(
        value: club,
        onRetry: () => ref.invalidate(currentClubProvider),
        data: (club) {
          final activities = ref.watch(clubActivitiesProvider(club.id, year));
          return AsyncView(
            value: activities,
            onRetry: () =>
                ref.invalidate(clubActivitiesProvider(club.id, year)),
            data: (activities) => activities.isEmpty
                ? EmptyView(
                    icon: Icons.event_outlined,
                    title: S.activitiesEmptyTitle,
                    hint: S.activitiesEmptyHint,
                    actionLabel: S.newActivity,
                    onAction: () => context.go(Routes.newActivity),
                  )
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppTheme.screenPadding),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '${year.label} · '
                            '${S.activitiesCount(activities.length)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ),
                      const Divider(),
                      Expanded(
                        child: ListView.separated(
                          itemCount: activities.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (context, index) =>
                              _ActivityRow(activity: activities[index]),
                        ),
                      ),
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class _ActivityRow extends ConsumerWidget {
  const _ActivityRow({required this.activity});

  final Activity activity;

  Future<void> _cancel(BuildContext context, WidgetRef ref) async {
    // O segundo toque é requisito: a confirmação diz **quantos** perdem pontos
    // e **quanto** cada um perde, antes de qualquer coisa acontecer.
    final confirmed = await confirmAction(
      context,
      title: S.cancelActivityQuestion(activity.name),
      message:
          '${S.cancelActivityImpact(activity.attendanceCount, activity.points)}'
          '\n\n${S.cancelKeepsHistory}',
      confirmLabel: S.confirmCancelActivity,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final result = await ref.read(cancelActivityProvider)(activity.id);
    if (!context.mounted) return;

    switch (result) {
      case Success():
        ref.invalidate(clubActivitiesProvider);
        ref.invalidate(clubRankingProvider);
      case Failed(:final failure):
        showDone(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return ListTile(
      contentPadding: const EdgeInsets.only(
        left: AppTheme.screenPadding,
        right: AppTheme.space4,
      ),
      title: Text(
        activity.name,
        style: theme.textTheme.titleMedium,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        // Cancelada aparece **em palavra**, nunca só em cor.
        activity.isCanceled
            ? '${Fmt.dayMonth(activity.date)} · ${activity.points} '
                  '${S.pointsShort} · ${S.canceled}'
            : '${Fmt.dayMonth(activity.date)} · '
                  '${S.activitySubtitle(activity.points, activity.attendanceCount)}',
        style: theme.textTheme.bodySmall,
      ),
      trailing: PopupMenuButton<String>(
        onSelected: (value) => switch (value) {
          'attendance' => context.go(Routes.toAttendance(activity.id)),
          'edit' => context.go(Routes.toEditActivity(activity.id)),
          _ => _cancel(context, ref),
        },
        itemBuilder: (context) => [
          const PopupMenuItem(
            value: 'attendance',
            child: Text(S.takeAttendance),
          ),
          const PopupMenuItem(value: 'edit', child: Text(S.edit)),
          if (activity.canBeCanceled)
            const PopupMenuItem(value: 'cancel', child: Text(S.cancelActivity)),
        ],
      ),
    );
  }
}
