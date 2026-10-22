import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/sign_out.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';
import 'package:lions_club_points/features/admin/presentation/widgets/admin_invite_card.dart';
import 'package:lions_club_points/features/admin/presentation/widgets/admin_invite_tile.dart';

/// Área do administrador da plataforma.
///
/// Duas frentes, nesta ordem: **os convites de fundação**, que é o que se faz
/// com frequência, e a **lista de clubes**, que se abre quando algum deles
/// precisa de socorro.
///
/// Quem não é administrador não chega aqui: a rota responde como inexistente,
/// sem informar que a área existe.
class AdminPage extends ConsumerWidget {
  const AdminPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final clubs = ref.watch(adminClubsProvider);

    // A recusa vem da camada de dados (sessão que não é de superuser); quem
    // protege os dados de cada clube são as API Rules.
    if (clubs.error is PermissionDenied || clubs.error is NotFound) {
      return const NotFoundPage();
    }

    return AppScaffold(
      title: S.adminTitle,
      // Esta área não tem gaveta, então a saída vem na barra: sem ela, o
      // administrador da plataforma entra e não tem por onde sair.
      actions: const [SignOutButton()],
      body: ListView(
        children: const [
          SectionHeader(S.founderInvitesTitle),
          AdminInviteCard(),
          SizedBox(height: AppTheme.space8),
          _InvitesSection(),
          Divider(),
          SectionHeader(S.adminTitle),
          _ClubsSection(),
        ],
      ),
    );
  }
}

/// A lista de convites de fundação.
///
/// **Widget próprio, e não um `AsyncView` solto na `ListView`.** Dois motivos,
/// ambos concretos: as duas seções falham de forma independente — uma falha ao
/// listar convites não pode derrubar a lista de clubes —, e `AsyncView` marca
/// erro e carregamento com chaves fixas, então dois deles na mesma árvore
/// fariam `findsOneWidget` encontrar dois widgets num teste que não tem nada de
/// errado.
class _InvitesSection extends ConsumerWidget {
  const _InvitesSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(nowProvider);

    return AsyncView(
      value: ref.watch(adminInvitesProvider),
      onRetry: () => ref.invalidate(adminInvitesProvider),
      // O esqueleto padrão é uma `ListView`, e dentro de outra `ListView` ele
      // não tem altura e estoura. Aqui o carregamento é discreto de propósito:
      // o cartão de emissão acima já está utilizável.
      loading: const SizedBox.shrink(),
      data: (invites) => invites.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppTheme.screenPadding),
              child: Footnote(S.founderInvitesEmpty),
            )
          : Column(
              children: [
                for (final invite in invites) AdminInviteTile(invite: invite, now: now),
              ],
            ),
    );
  }
}

/// A lista de clubes da plataforma.
class _ClubsSection extends ConsumerWidget {
  const _ClubsSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return AsyncView(
      value: ref.watch(adminClubsProvider),
      onRetry: () => ref.invalidate(adminClubsProvider),
      // Altura fixa pelo mesmo motivo da seção acima: o esqueleto padrão é uma
      // `ListView`, que dentro desta não tem altura.
      loading: const SizedBox(height: AppTheme.space32),
      data: (clubs) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.screenPadding,
              vertical: AppTheme.space8,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(S.clubsCount(clubs.length), style: theme.textTheme.bodySmall),
            ),
          ),
          for (final club in clubs) _ClubRow(club: club),
        ],
      ),
    );
  }
}

/// Uma linha da lista de clubes.
///
/// **Navega em vez de abrir menu.** As ações sobre um clube — bloquear, reabrir
/// ano, mexer em acesso — pedem contexto: quem tem acesso hoje, que anos estão
/// encerrados. O menu na linha oferecia essas decisões sem nada disso à vista.
class _ClubRow extends StatelessWidget {
  const _ClubRow({required this.club});

  final AdminClub club;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return ListTile(
      key: AdminKeys.clubRow(club.id),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: AppTheme.screenPadding,
      ),
      title: Text(club.name, style: theme.textTheme.titleMedium),
      subtitle: Text(
        // O estado de bloqueio vem em palavra, nunca só em cor.
        '${club.state} · ${S.membersCount(club.memberCount)} · '
        '${club.isBlocked ? S.blocked : S.active}',
        style: theme.textTheme.bodySmall,
      ),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(Routes.toAdminClub(club.id)),
    );
  }
}
