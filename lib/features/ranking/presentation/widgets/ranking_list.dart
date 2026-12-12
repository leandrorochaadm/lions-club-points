import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/theme/lions_sizes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:tekton_core/tekton_core.dart' show AppSpacing;

/// A lista do ranking, do 1º ao último.
///
/// Sem corte de quantidade e sem "ver mais": quem tem zero aparece no fim, com
/// zero. A posição vem pronta da entidade — o widget nunca calcula colocação
/// nem ordena.
class RankingList extends StatelessWidget {
  const RankingList({
    required this.ranking,
    this.onTapMember,
    this.header,
    this.footer,
    super.key,
  });

  final Ranking ranking;

  /// Abre o extrato. Nulo quando o extrato não é alcançável dali.
  final void Function(RankingEntry entry)? onTapMember;

  final Widget? header;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final entries = ranking.entries;
    return ListView.separated(
      // O último item precisa passar da barra inferior fixa.
      padding: const EdgeInsets.only(bottom: AppSpacing.s32),
      itemCount: entries.length + (header == null ? 0 : 1) + (footer == null ? 0 : 1),
      separatorBuilder: (context, index) => const Divider(),
      itemBuilder: (context, index) {
        var position = index;
        if (header != null) {
          if (index == 0) return header!;
          position -= 1;
        }
        if (position >= entries.length) return footer!;

        final entry = entries[position];
        return RankingRow(
          key: RankingKeys.row(entry.memberId),
          entry: entry,
          onTap: onTapMember == null ? null : () => onTapMember!(entry),
        );
      },
    );
  }
}

/// Uma linha do ranking.
///
/// Hierarquia pela tipografia, não por cor: o nome é o elemento mais forte, a
/// pontuação vem em seguida e as participações são texto de apoio.
class RankingRow extends StatelessWidget {
  const RankingRow({required this.entry, this.onTap, super.key});

  final RankingEntry entry;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    // Pódio contido: número maior nas três primeiras posições, amarelo só no
    // 1º lugar, e nenhuma linha ganha fundo ou cartão próprio — a altura
    // continua idêntica, para a lista não perder ritmo.
    final positionStyle = switch (entry) {
      RankingEntry(isFirstPlace: true) => theme.firstPlaceStyle,
      RankingEntry(isPodium: true) => theme.podiumStyle,
      _ => theme.rankStyle,
    };

    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: LionsSizes.listRowHeight),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s8,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              SizedBox(
                // Largura fixa para a coluna de posição não dançar entre as
                // linhas; folgada o bastante para "48º" em corpo 24 com a
                // fonte do sistema ampliada.
                width: 52,
                child: Text(
                  Fmt.ordinal(entry.position),
                  style: positionStyle,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      entry.fullName,
                      style: theme.textTheme.titleMedium,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacing.s4),
                    Text(
                      '${entry.points} ${S.points} · '
                      '${S.participations(entry.participations)}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
