import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/catalog_page.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/bonus/presentation/providers/bonus_providers.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Motivos de pontos avulsos.
///
/// Mesma tela dos tipos de atividade — os dois catálogos têm a mesma forma e a
/// mesma regra: alterar o valor não muda o que já foi lançado.
class BonusReasonsPage extends ConsumerWidget {
  const BonusReasonsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider);

    return AsyncView(
      value: club,
      onRetry: () => ref.invalidate(currentClubProvider),
      data: (club) {
        final reasons = ref.watch(allBonusReasonsProvider(club.id));
        final repository = ref.watch(bonusReasonRepositoryProvider);

        void refresh() {
          ref
            ..invalidate(allBonusReasonsProvider(club.id))
            ..invalidate(offeredBonusReasonsProvider(club.id))
            ..invalidate(clubPointsTableProvider(club.id));
        }

        return CatalogPage(
          key: BonusReasonsKeys.page,
          title: S.bonusReasonsTitle,
          footnote: S.bonusReasonsFootnote,
          items: reasons.whenData(
            (reasons) => [
              for (final reason in reasons)
                CatalogItem(
                  id: reason.id,
                  name: reason.name,
                  points: reason.defaultPoints,
                  isOffered: reason.isOffered,
                ),
            ],
          ),
          onRetry: refresh,
          onSave:
              ({String? id, required String name, required int points}) async {
                final result = id == null
                    ? await repository.create(
                        clubId: club.id,
                        name: name,
                        defaultPoints: points,
                      )
                    : await repository.update(
                        id: id,
                        name: name,
                        defaultPoints: points,
                      );
                refresh();
                return result.map((_) {});
              },
          onArchive: (id) async {
            final result = await repository.archive(id);
            refresh();
            return result;
          },
        );
      },
    );
  }
}
