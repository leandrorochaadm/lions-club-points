import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/ranking/domain/entities/statement.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Extrato do associado: como o total dele se formou.
///
/// Uma lista, por data. A observação e a causa global aparecem quando existem —
/// as duas são da participação, e por isso valem para qualquer linha.
///
/// Pelo endereço público, só existe para quem aparece no ranking daquele ano —
/// dirigente do ano e quem saiu do clube recebem "não encontrado", e o extrato
/// deles é alcançável apenas pela lista de associados, com login.
class StatementPage extends ConsumerWidget {
  /// Extrato público, pelo link do clube.
  const StatementPage.public({
    required this.memberId,
    required this.year,
    required String this.slug,
    super.key,
  });

  /// Extrato pela lista de associados, com login — alcança qualquer associado.
  const StatementPage.private({
    required this.memberId,
    required this.year,
    super.key,
  }) : slug = null;

  final String memberId;
  final LionsYear year;
  final String? slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = slug == null
        ? memberStatementProvider(memberId, year)
        : publicMemberStatementProvider(slug!, year, memberId);

    final statement = ref.watch(provider);

    return AppScaffold(
      title: statement.value?.memberName ?? '',
      body: AsyncView(
        value: statement,
        onRetry: () => ref.invalidate(provider),
        data: (statement) => Column(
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
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.statement});

  final Statement statement;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(AppTheme.screenPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(statement.memberName, style: theme.textTheme.titleLarge),
          const SizedBox(height: AppTheme.space4),
          Text(
            '${S.pointsLabel(statement.total)} · '
            '${S.participations(statement.participations)}',
            style: theme.textTheme.bodyMedium,
          ),
          if (statement.position != null) ...[
            const SizedBox(height: AppTheme.space4),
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
        horizontal: AppTheme.screenPadding,
        vertical: AppTheme.space12,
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
          const SizedBox(width: AppTheme.space8),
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
                  const SizedBox(height: AppTheme.space4),
                  Text('"${entry.note}"', style: theme.textTheme.bodySmall),
                ],
                // A causa global, quando há. Mesmo lugar e estilo da
                // observação, sem aspas: é um nome de lista, não uma frase
                // escrita pelo secretário.
                if (entry.cause case final cause?) ...[
                  const SizedBox(height: AppTheme.space4),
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
          const SizedBox(width: AppTheme.space8),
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
      padding: const EdgeInsets.all(AppTheme.screenPadding),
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
