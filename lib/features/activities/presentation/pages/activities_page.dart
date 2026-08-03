import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Participações do ano leonístico.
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
          key: ActivitiesKeys.addButton,
          icon: const Icon(Icons.add),
          tooltip: S.newActivity,
          onPressed: () => context.go(Routes.newActivity),
        ),
      ],
      body: AsyncView(
        key: ActivitiesKeys.clubAsyncView,
        value: club,
        onRetry: () => ref.invalidate(currentClubProvider),
        data: (club) {
          final activities = ref.watch(clubActivitiesProvider(club.id, year));
          return AsyncView(
            key: ActivitiesKeys.listAsyncView,
            value: activities,
            onRetry: () => ref.invalidate(clubActivitiesProvider(club.id, year)),
            data: (activities) => activities.isEmpty
                ? EmptyView(
                    key: ActivitiesKeys.emptyAddAction,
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
                          key: ActivitiesKeys.list,
                          itemCount: activities.length,
                          separatorBuilder: (_, _) => const Divider(),
                          itemBuilder: (context, index) => _ActivityRow(activity: activities[index]),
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

  /// A observação, ou a causa global quando não há observação. Nula quando não
  /// há nenhuma das duas — e aí a linha não existe, em vez de ficar em branco.
  String? get _secondLine => activity.note ?? activity.globalCauseName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return ListTile(
      contentPadding: const EdgeInsets.only(
        left: AppTheme.screenPadding,
        right: AppTheme.space4,
      ),
      // Três linhas de subtítulo não caberiam na altura padrão do `ListTile`.
      isThreeLine: _secondLine != null,
      title: Text(
        activity.name,
        style: theme.textTheme.titleMedium,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            // Cancelada aparece **em palavra**, nunca só em cor.
            activity.isCanceled
                ? '${Fmt.dayMonth(activity.date)} · ${activity.points} '
                      '${S.pointsShort} · ${S.canceled}'
                : '${Fmt.dayMonth(activity.date)} · '
                      '${S.activitySubtitle(activity.points, activity.attendanceCount)}',
            style: theme.textTheme.bodySmall,
          ),
          // A terceira linha: observação, ou a causa global quando não há
          // observação. Entrou porque os antigos avulsos passaram a viver nesta
          // lista, e o nome deles é o nome do tipo — 'Trazer associado novo'
          // repetido em todo lançamento daquele tipo. Sem a observação as linhas
          // ficam indistinguíveis, e era exatamente para isso que a lista de
          // conferência de avulsos a mostrava. Uma linha só, truncada: a
          // observação pode ser longa, e a lista é de relance.
          if (_secondLine case final second?)
            Text(
              second,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
      trailing: PopupMenuButton<String>(
        key: ActivitiesKeys.menu(activity.id),
        // Sem item de presença: marcar presença **é** editar a participação, no
        // mesmo formulário em que ela foi lançada. Dois itens de menu levando à
        // mesma tela só fariam o secretário escolher entre sinônimos.
        onSelected: (value) => switch (value) {
          'edit' => context.go(Routes.toEditActivity(activity.id)),
          _ => _cancel(context, ref),
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            key: ActivitiesKeys.menuEdit(activity.id),
            value: 'edit',
            child: const Text(S.edit),
          ),
          if (activity.canBeCanceled)
            PopupMenuItem(
              key: ActivitiesKeys.menuCancel(activity.id),
              value: 'cancel',
              child: const Text(S.cancelActivity),
            ),
        ],
      ),
    );
  }
}
