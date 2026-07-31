import 'package:flutter/material.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';

/// Cabeçalho do ranking: nome do clube e ano, com o seletor de ano.
///
/// Sem brasão: dentro do sistema o cabeçalho traz só o nome do clube em texto —
/// cada pixel de altura no topo é um nome a menos visível na lista.
///
/// `clubName` recebe `Club.shortName`, não `Club.name`: em 360 px o prefixo
/// `Lions Clube` empurraria para as reticências a parte que identifica o clube.
class RankingTitle extends StatelessWidget {
  const RankingTitle({required this.clubName, required this.year, super.key});

  final String clubName;
  final LionsYear year;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          clubName,
          style: theme.textTheme.titleLarge?.copyWith(
            color: theme.colorScheme.onPrimary,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        Text(
          '${S.rankingTitle} ${year.label}',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onPrimary,
          ),
        ),
      ],
    );
  }
}

/// Seletor de ano. Oferece **apenas** os anos com atividade lançada.
class YearSelector extends StatelessWidget {
  const YearSelector({
    required this.years,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  final List<LionsYear> years;
  final LionsYear selected;
  final ValueChanged<LionsYear> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Um ano só não é escolha: mostrar um seletor de uma opção confunde.
    if (years.length <= 1) return const SizedBox.shrink();

    return PopupMenuButton<LionsYear>(
      key: RankingKeys.yearSelector,
      tooltip: S.yearSelectorLabel,
      initialValue: selected,
      onSelected: onChanged,
      itemBuilder: (context) => [
        for (final year in years)
          PopupMenuItem(value: year, child: Text(year.label)),
      ],
      child: Semantics(
        label: S.yearSelectorLabel,
        button: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.space12,
            vertical: AppTheme.space12,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                selected.label,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onPrimary,
                ),
              ),
              Icon(Icons.arrow_drop_down, color: theme.colorScheme.onPrimary),
            ],
          ),
        ),
      ),
    );
  }
}

/// Faixa do ano encerrado, logo abaixo do título.
///
/// Comunica que aquele número não muda mais e dá peso institucional ao
/// resultado. Se o ano foi reaberto, a faixa muda — **a informação nunca
/// some**.
class YearStatusBanner extends StatelessWidget {
  const YearStatusBanner({required this.status, super.key});

  final YearStatus status;

  @override
  Widget build(BuildContext context) {
    if (status.wasReopened) {
      return InfoBanner(S.reopenedAt(Fmt.date(status.reopenedAt!)));
    }
    if (status.isClosed) {
      return InfoBanner(S.officialResult(Fmt.date(status.closedAt!)));
    }
    return const SizedBox.shrink();
  }
}
