import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/points_table.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppSpacing, HairlineDivider, Reveal, ThemeContext;

/// Tabela de pontos: quanto vale cada tipo de participação.
///
/// Pública como o ranking — o associado descobre como ganhar pontos sem
/// precisar perguntar a ninguém. Os valores são sempre os atuais.
/// A tela é a mesma nas duas rotas; só muda de onde a tabela vem — e, por
/// consequência, para onde a seta de voltar leva. Pelo endereço público, volta
/// ao ranking público; com login, ao ranking logado, com o menu no lugar.
class PointsTablePage extends ConsumerWidget {
  /// Tabela pelo link divulgável do clube, sem login.
  const PointsTablePage.public({required String this.slug, super.key});

  /// Tabela pelo menu, com sessão — o clube vem do vínculo de quem está logado,
  /// nunca do endereço.
  const PointsTablePage.private({super.key}) : slug = null;

  final String? slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppScaffold(
      title: S.pointsTable,
      body: slug == null ? const _PrivateTable() : _PublicTable(slug: slug!),
    );
  }
}

class _PublicTable extends ConsumerWidget {
  const _PublicTable({required this.slug});

  final String slug;

  @override
  Widget build(BuildContext context, WidgetRef ref) => _Table(
    table: ref.watch(publicPointsTableProvider(slug)),
    onRetry: () => ref.invalidate(publicPointsTableProvider(slug)),
  );
}

/// Com sessão o clube é resolvido pelo vínculo, então a tabela depende de uma
/// leitura a mais — a mesma que o ranking logado já faz.
class _PrivateTable extends ConsumerWidget {
  const _PrivateTable();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider);

    return AsyncView(
      value: club,
      onRetry: () => ref.invalidate(currentClubProvider),
      data: (club) => _Table(
        table: ref.watch(clubPointsTableProvider(club.id)),
        onRetry: () => ref.invalidate(clubPointsTableProvider(club.id)),
      ),
    );
  }
}

class _Table extends StatelessWidget {
  const _Table({required this.table, required this.onRetry});

  final AsyncValue<PointsTable> table;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return AsyncView(
      value: table,
      onRetry: onRetry,
      // Uma lista, sem cabeçalho de grupo. Os dois grupos — 'ATIVIDADES' e
      // 'OUTRAS CONTRIBUIÇÕES' — separavam tipos de motivos, e o associado que
      // lê esta tela nunca precisou saber em qual metade um item estava: ele
      // precisa saber quanto vale.
      data: (table) => Reveal(
        id: 'points-table-list',
        child: ListView(
          key: RankingKeys.pointsTableList,
          children: [
            for (final row in table.rows) _Row(row: row),
            const HairlineDivider(),
            Reveal(
              id: 'points-table-footnote',
              delay: context.motion.staggerInterval,
              child: const Footnote(S.pointsTableFootnote),
            ),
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
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s12,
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
                    padding: const EdgeInsets.only(top: AppSpacing.s4),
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
          const SizedBox(width: AppSpacing.s12),
          Text('${row.points}', style: theme.tabularNumber),
        ],
      ),
    );
  }
}
