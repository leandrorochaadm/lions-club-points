import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/bonus/domain/entities/bonus_entry.dart';
import 'package:lions_club_points/features/bonus/presentation/providers/bonus_providers.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

/// Conferência dos lançamentos avulsos do ano.
///
/// Numa tela só: o que foi dado, para quem, por qual motivo, com qual
/// observação e por quem foi lançado.
class BonusEntriesPage extends ConsumerWidget {
  const BonusEntriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider);
    final year = ref.watch(currentLionsYearProvider);

    return AppScaffold(
      title: S.bonusTitle,
      actions: [
        IconButton(
          key: BonusEntriesKeys.addButton,
          icon: const Icon(Icons.add),
          tooltip: S.newBonusEntry,
          onPressed: () => context.go(Routes.newBonusEntry),
        ),
      ],
      body: AsyncView(
        key: BonusEntriesKeys.clubAsyncView,
        value: club,
        onRetry: () => ref.invalidate(currentClubProvider),
        data: (club) {
          final entries = ref.watch(clubBonusEntriesProvider(club.id, year));
          return AsyncView(
            key: BonusEntriesKeys.listAsyncView,
            value: entries,
            onRetry: () =>
                ref.invalidate(clubBonusEntriesProvider(club.id, year)),
            data: (entries) => entries.isEmpty
                ? EmptyView(
                    key: BonusEntriesKeys.emptyAddAction,
                    icon: Icons.star_outline,
                    title: S.bonusEmptyTitle,
                    hint: S.bonusEmptyHint,
                    actionLabel: S.newBonusEntry,
                    onAction: () => context.go(Routes.newBonusEntry),
                  )
                : ListView(
                    key: BonusEntriesKeys.list,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(AppTheme.screenPadding),
                        child: Text(
                          '${year.label} · ${S.bonusCount(entries.length)}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      const Divider(),
                      for (final entry in entries) ...[
                        _EntryRow(
                          key: BonusEntriesKeys.row(entry.id),
                          entry: entry,
                        ),
                        const Divider(),
                      ],
                    ],
                  ),
          );
        },
      ),
    );
  }
}

class _EntryRow extends StatelessWidget {
  const _EntryRow({required this.entry, super.key});

  final BonusEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.screenPadding,
        vertical: AppTheme.space12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(Fmt.dayMonth(entry.date), style: theme.textTheme.bodySmall),
              const SizedBox(width: AppTheme.space8),
              Expanded(
                child: Text(
                  entry.reasonName,
                  style: theme.textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.space4),
          Text(
            '${entry.memberName} · ${entry.points} ${S.pointsShort}',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: AppTheme.space4),
          Text('"${entry.note}"', style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
