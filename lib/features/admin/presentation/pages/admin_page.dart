import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/sign_out.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';
import 'package:lions_club_points/features/admin/presentation/widgets/admin_invite_card.dart';
import 'package:lions_club_points/features/admin/presentation/widgets/admin_invite_tile.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppNavigationTile, AppSpacing, HairlineDivider, Reveal, Skeleton, SkeletonBox, StaggeredEntrance, ThemeContext;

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

    // A recusa vem da RLS, que é quem de fato protege — aqui apenas não se
    // revela que existe algo ali.
    if (clubs.error is PermissionDenied || clubs.error is NotFound) {
      return const NotFoundPage();
    }

    return AppScaffold(
      title: S.adminTitle,
      // Esta área não tem gaveta, então a saída vem na barra: sem ela, o
      // administrador da plataforma entra e não tem por onde sair.
      actions: const [SignOutButton()],
      body: ListView(
        children: [
          const Reveal(
            id: 'admin-founder-invites',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(S.founderInvitesTitle),
                AdminInviteCard(),
                SizedBox(height: AppSpacing.s8),
                _InvitesSection(),
              ],
            ),
          ),
          const HairlineDivider(),
          Reveal(
            id: 'admin-clubs',
            delay: context.motion.staggerInterval,
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SectionHeader(S.adminTitle),
                _ClubsSection(),
              ],
            ),
          ),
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
      // não tem altura e estoura.
      loading: const _SectionSkeleton(),
      data: (invites) => invites.isEmpty
          ? const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: Footnote(S.founderInvitesEmpty),
            )
          : Column(
              children: [
                for (final (index, invite) in invites.indexed)
                  StaggeredEntrance(
                    index: index,
                    enabled: true,
                    child: AdminInviteTile(invite: invite, now: now),
                  ),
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
      // Mesmo motivo da seção acima.
      loading: const _SectionSkeleton(),
      data: (clubs) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.s16,
              vertical: AppSpacing.s8,
            ),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(S.clubsCount(clubs.length), style: theme.textTheme.bodySmall),
            ),
          ),
          for (final (index, club) in clubs.indexed)
            StaggeredEntrance(
              index: index,
              enabled: true,
              child: _ClubRow(club: club),
            ),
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
  Widget build(BuildContext context) => AppNavigationTile(
    key: AdminKeys.clubRow(club.id),
    title: club.name,
    // O estado de bloqueio vem em palavra, nunca só em cor.
    subtitle:
        '${club.state} · ${S.membersCount(club.memberCount)} · '
        '${club.isBlocked ? S.blocked : S.active}',
    onTap: () => context.push(Routes.toAdminClub(club.id)),
  );
}

/// Carregamento de uma seção dentro da lista da página.
class _SectionSkeleton extends StatelessWidget {
  const _SectionSkeleton();

  @override
  Widget build(BuildContext context) => const Skeleton(
    child: Padding(
      padding: EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.s8,
        children: [
          SkeletonBox(height: AppSpacing.s32),
          SkeletonBox(height: AppSpacing.s32),
        ],
      ),
    ),
  );
}
