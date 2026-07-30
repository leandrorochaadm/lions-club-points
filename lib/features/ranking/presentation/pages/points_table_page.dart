import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Tabela de pontos: quanto vale cada tipo de atividade e cada motivo.
///
/// Pública como o ranking — o associado descobre como ganhar pontos sem
/// precisar perguntar a ninguém. Os valores são sempre os atuais.
class PointsTablePage extends ConsumerWidget {
  const PointsTablePage({required this.slug, super.key});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final table = ref.watch(publicPointsTableProvider(slug));

    return AppScaffold(
      title: S.pointsTable,
      body: AsyncView(
        value: table,
        onRetry: () => ref.invalidate(publicPointsTableProvider(slug)),
        data: (table) => ListView(
          key: RankingKeys.pointsTableList,
          children: [
            if (table.activityTypes.isNotEmpty) ...[
              const SectionHeader(S.activitiesGroup),
              for (final row in table.activityTypes) _Row(row: row),
            ],
            if (table.bonusReasons.isNotEmpty) ...[
              const SectionHeader(S.otherContributionsGroup),
              for (final row in table.bonusReasons) _Row(row: row),
            ],
            const Divider(),
            const Footnote(S.pointsTableFootnote),
          ],
        ),
      ),
    );
  }
}

/// Nome à esquerda, valor à direita com largura tabular — a coluna de pontos
/// não dança entre as linhas.
class _Row extends StatelessWidget {
  const _Row({required this.row});

  final PointsTableRow row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.screenPadding,
        vertical: AppTheme.space12,
      ),
      child: Row(
        children: [
          Expanded(child: Text(row.name, style: theme.textTheme.bodyLarge)),
          const SizedBox(width: AppTheme.space12),
          Text('${row.points}', style: theme.tabularNumber),
        ],
      ),
    );
  }
}
