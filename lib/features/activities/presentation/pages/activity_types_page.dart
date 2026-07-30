import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/catalog_page.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Tipos de atividade do clube.
///
/// Alterar o valor vale para as próximas atividades; as já lançadas mantêm o
/// que tinham, porque a pontuação é copiada no cadastro da atividade.
class ActivityTypesPage extends ConsumerWidget {
  const ActivityTypesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider);

    return AsyncView(
      value: club,
      onRetry: () => ref.invalidate(currentClubProvider),
      data: (club) {
        final types = ref.watch(allActivityTypesProvider(club.id));
        final repository = ref.watch(activityTypeRepositoryProvider);

        void refresh() {
          ref
            ..invalidate(allActivityTypesProvider(club.id))
            ..invalidate(offeredActivityTypesProvider(club.id))
            ..invalidate(clubPointsTableProvider(club.id));
        }

        return CatalogPage(
          key: ActivityTypesKeys.page,
          title: S.activityTypesTitle,
          footnote: S.activityTypesFootnote,
          items: types.whenData(
            (types) => [
              for (final type in types)
                CatalogItem(
                  id: type.id,
                  name: type.name,
                  points: type.defaultPoints,
                  isOffered: type.isOffered,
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
