import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/version_label.dart';

/// Menu do clube.
///
/// O que é caminho de todo dia — atividades, associados, pontos avulsos — fica
/// em cima; o que é configuração vem depois da divisória. "Nova reunião" **não**
/// está aqui: é a ação principal e vive na parte de baixo do ranking, ao
/// alcance do polegar.
class ClubMenu extends ConsumerWidget {
  const ClubMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Drawer(
      child: SafeArea(
        // `Column` com `Expanded`, e não uma `ListView` só: a versão é rodapé,
        // fica colada embaixo mesmo quando a lista rola. Como último item da
        // lista ela sumiria da vista em tela baixa, que é onde a pergunta "qual
        // versão você está usando?" costuma ser feita.
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: AppTheme.space8),
                children: [
                  const _Item(
                    key: ClubMenuKeys.activitiesItem,
                    icon: Icons.event,
                    label: S.activitiesTitle,
                    route: Routes.activities,
                  ),
                  const _Item(
                    key: ClubMenuKeys.membersItem,
                    icon: Icons.people_outline,
                    label: S.membersTitle,
                    route: Routes.members,
                  ),
                  const _Item(
                    key: ClubMenuKeys.bonusItem,
                    icon: Icons.star_outline,
                    label: S.bonusTitle,
                    route: Routes.bonusEntries,
                  ),
                  const Divider(),
                  const _Item(
                    key: ClubMenuKeys.activityTypesItem,
                    icon: Icons.label_outline,
                    label: S.activityTypesTitle,
                    route: Routes.activityTypes,
                  ),
                  const _Item(
                    key: ClubMenuKeys.bonusReasonsItem,
                    icon: Icons.label_outline,
                    label: S.bonusReasonsTitle,
                    route: Routes.bonusReasons,
                  ),
                  const _Item(
                    key: ClubMenuKeys.accessesItem,
                    icon: Icons.key_outlined,
                    label: S.accessTitle,
                    route: Routes.accesses,
                  ),
                  const _Item(
                    key: ClubMenuKeys.closeYearItem,
                    icon: Icons.lock_outline,
                    label: S.closeYear,
                    route: Routes.closeYear,
                  ),
                  const Divider(),
                  ListTile(
                    key: ClubMenuKeys.signOutItem,
                    leading: const Icon(Icons.logout),
                    title: const Text(S.signOut),
                    onTap: () async {
                      Navigator.of(context).pop();
                      await ref.read(authRepositoryProvider).signOut();
                      if (context.mounted) context.go(Routes.home);
                    },
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppTheme.screenPadding,
                vertical: AppTheme.space8,
              ),
              // Alinhado à esquerda, na mesma margem dos itens acima.
              child: Align(
                alignment: Alignment.centerLeft,
                child: VersionLabel(key: ClubMenuKeys.version),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Item extends StatelessWidget {
  const _Item({
    required this.icon,
    required this.label,
    required this.route,
    super.key,
  });

  final IconData icon;
  final String label;
  final String route;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(label),
    onTap: () {
      Navigator.of(context).pop();
      context.go(route);
    },
  );
}
