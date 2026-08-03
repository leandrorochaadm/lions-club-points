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

/// Tabela de pontos: quanto vale cada tipo de participação.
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
        // Uma lista, sem cabeçalho de grupo. Os dois grupos — 'ATIVIDADES' e
        // 'OUTRAS CONTRIBUIÇÕES' — separavam tipos de motivos, e o associado que
        // lê esta tela nunca precisou saber em qual metade um item estava: ele
        // precisa saber quanto vale.
        data: (table) => ListView(
          key: RankingKeys.pointsTableList,
          children: [
            for (final row in table.rows) _Row(row: row),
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
        // `start`: com a descrição, a linha cresce para baixo, e os pontos
        // precisam ficar alinhados ao nome — não centralizados no bloco.
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(row.name, style: theme.textTheme.bodyLarge),
                // A descrição é o que ocupou o lugar do cabeçalho de grupo: ela
                // explica o item em vez de dizer de qual catálogo ele vinha.
                if (row.description case final description?)
                  Padding(
                    padding: const EdgeInsets.only(top: AppTheme.space4),
                    child: Text(
                      description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppTheme.space12),
          Text('${row.points}', style: theme.tabularNumber),
        ],
      ),
    );
  }
}
