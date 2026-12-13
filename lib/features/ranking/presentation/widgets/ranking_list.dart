import 'package:flutter/material.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/theme/lions_sizes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AnimatedCount,
        AppIconView,
        AppListView,
        AppIcons,
        AppSizes,
        AppSpacing,
        HairlineDivider,
        HeroScope,
        PopIn,
        PressScale,
        Reveal,
        TabularText,
        ThemeContext,
        ValueSwitcher;

/// Fixed width so the position column doesn't jitter between rows; roomy enough
/// for "48º" at size 24 with enlarged system font.
const double _positionColumnWidth = 52;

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
    return AppListView.separated(
      // O último item precisa passar da barra inferior fixa.
      padding: const EdgeInsets.only(bottom: AppSpacing.s32),
      itemCount: entries.length + (header == null ? 0 : 1) + (footer == null ? 0 : 1),
      separatorBuilder: (context, index) => const HairlineDivider(),
      itemBuilder: (context, index) {
        var position = index;
        if (header != null) {
          if (index == 0) return header!;
          position -= 1;
        }
        if (position >= entries.length) return footer!;

        final entry = entries[position];
        // AppListView copies the key of the item's top widget to its entrance wrapper; the Builder keeps
        // the row key on the row alone, so it identifies a single widget.
        return Builder(
          builder: (context) => RankingRow(
            key: RankingKeys.row(entry.memberId),
            entry: entry,
            onTap: onTapMember == null ? null : () => onTapMember!(entry),
          ),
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

    // The name flies to the statement header.
    final name = Hero(
      tag: HeroScope.list.tagFor(entry.memberId),
      child: Material(
        type: MaterialType.transparency,
        child: Text(
          entry.fullName,
          style: theme.textTheme.titleMedium,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );

    return PressScale(
      onTap: onTap,
      enabled: onTap != null,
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
                width: _positionColumnWidth,
                child: ValueSwitcher(
                  valueKey: entry.position,
                  alignment: Alignment.centerRight,
                  child: Text(
                    Fmt.ordinal(entry.position),
                    style: positionStyle,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (entry.isFirstPlace)
                      Row(
                        children: [
                          _FirstPlaceTrophy(memberId: entry.memberId),
                          const SizedBox(width: AppSpacing.s4),
                          Flexible(child: name),
                        ],
                      )
                    else
                      name,
                    const SizedBox(height: AppSpacing.s4),
                    AnimatedCount(
                      value: entry.points,
                      format: (shown) => '${shown.toInt()} ${S.points} · ${S.participations(entry.participations)}',
                      style: theme.textTheme.bodySmall?.tabular,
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

/// The trophy of the first place: enters with the row and pops into size.
class _FirstPlaceTrophy extends StatelessWidget {
  const _FirstPlaceTrophy({required this.memberId});

  final String memberId;

  @override
  Widget build(BuildContext context) {
    return Reveal(
      id: 'ranking-first-place-$memberId',
      child: PopIn(
        child: AppIconView(AppIcons.trophy, active: true, size: AppSizes.iconSmall, color: context.colors.secondary),
      ),
    );
  }
}
