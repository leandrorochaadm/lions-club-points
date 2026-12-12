import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:tekton_core/tekton_core.dart' show AppSpacing;

/// Body of a statement: header, entries by date (or the empty state) and total.
class StatementView extends StatelessWidget {
  const StatementView({required this.statement, super.key});

  final Statement statement;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _Header(statement: statement),
      const Divider(),
      Expanded(
        child: statement.isEmpty
            ? const EmptyView(
                icon: Icons.receipt_long_outlined,
                title: S.statementEmptyTitle,
                hint: S.statementEmptyHint,
              )
            : ListView.separated(
                key: RankingKeys.statementList,
                itemCount: statement.byDate.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, index) => _Entry(entry: statement.byDate[index]),
              ),
      ),
      const Divider(),
      _Total(total: statement.total),
    ],
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.statement});

  final Statement statement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(statement.memberName, style: theme.textTheme.titleLarge),
          const SizedBox(height: AppSpacing.s4),
          Text(
            '${S.pointsLabel(statement.total)} · '
            '${S.participations(statement.participations)}',
            style: theme.textTheme.bodyMedium,
          ),
          if (statement.position != null) ...[
            const SizedBox(height: AppSpacing.s4),
            Text(
              S.rankPositionInYear(statement.position!, statement.year.label),
              style: theme.textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}

class _Entry extends StatelessWidget {
  const _Entry({required this.entry});

  final StatementEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s12,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 52,
            child: Text(
              Fmt.dayMonth(entry.date),
              style: theme.textTheme.bodySmall,
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.label, style: theme.textTheme.bodyLarge),
                // A observação é o que explica o ponto para quem contesta.
                // Antes valia só para o lançamento avulso; hoje vale para
                // qualquer participação, porque é a participação que ela
                // descreve — e continua opcional.
                if (entry.note != null && entry.note!.isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.s4),
                  Text('"${entry.note}"', style: theme.textTheme.bodySmall),
                ],
                // A causa global, quando há. Mesmo lugar e estilo da
                // observação, sem aspas: é um nome de lista, não uma frase
                // escrita pelo secretário.
                if (entry.cause case final cause?) ...[
                  const SizedBox(height: AppSpacing.s4),
                  Text(
                    cause,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.s8),
          Text('${entry.points}', style: theme.tabularNumber),
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.total});

  final int total;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      key: RankingKeys.statementTotal,
      padding: const EdgeInsets.all(AppSpacing.s16),
      child: Row(
        children: [
          Expanded(
            child: Text(S.statementTotal, style: theme.textTheme.titleMedium),
          ),
          Text('$total', style: theme.tabularNumber),
        ],
      ),
    );
  }
}
