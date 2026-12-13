import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/copy_to_clipboard.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';
import 'package:lions_club_points/features/admin/presentation/widgets/admin_access_section.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AppButton,
        AppButtonVariant,
        AppIcon,
        AppIconRole,
        AppIcons,
        AppListTile,
        AppSheetHeader,
        AppSpacing,
        AppTone,
        HairlineDivider,
        Reveal,
        ThemeContext,
        ValueSwitcher,
        showAppBottomSheet;

/// Um clube, como o administrador da plataforma o vê.
///
/// **É a tela do socorro.** Ela se abre quando algo já deu errado — o clube
/// perdeu o acesso, precisa ser contido, ou fechou um ano por engano —, e por
/// isso mostra o quadro inteiro numa leitura só: dados, quem tem acesso, o que
/// está encerrado. Decidir com metade da informação é o que se quer evitar.
class AdminClubPage extends ConsumerWidget {
  const AdminClubPage({required this.clubId, super.key});

  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail = ref.watch(adminClubDetailProvider(clubId));

    // Mesma resposta da lista: quem não é administrador não descobre que a área
    // existe nem trocando o endereço na barra.
    if (detail.error is PermissionDenied) return const NotFoundPage();

    return AppScaffold(
      title: S.adminClubTitle,
      body: AsyncView(
        value: detail,
        onRetry: () => ref.invalidate(adminClubDetailProvider(clubId)),
        // Built all at once, not lazily: it is a short, fixed set of sections.
        data: (detail) {
          Widget section(String id, int order, Widget child) => Reveal(
            id: 'admin-club-$id',
            delay: context.motion.staggerInterval * order,
            child: child,
          );

          return SingleChildScrollView(
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                section('data', 0, _Identification(detail: detail)),
                const HairlineDivider(),
                section('situation', 1, _Situation(detail: detail, clubId: clubId)),
                const HairlineDivider(),
                section('accesses', 2, const SectionHeader(S.adminAccessesTitle)),
                for (final role in ClubRole.values)
                  section('access-${role.value}', 3, AdminAccessSection(role: role, detail: detail, clubId: clubId)),
                const HairlineDivider(),
                section('closed-years', 4, _ClosedYears(detail: detail, clubId: clubId)),
                const HairlineDivider(),
                section('audit', 5, const Footnote(S.adminAuditFootnote)),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Identification extends StatelessWidget {
  const _Identification({required this.detail});

  final AdminClubDetail detail;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final club = detail.club;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(S.adminClubDataTitle),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            0,
            AppSpacing.s16,
            AppSpacing.s8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(club.name, style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpacing.s4),
              Text(
                '${club.city} — ${club.state} · ${S.division} ${club.division} · '
                '${S.district} ${club.district}',
                style: theme.textTheme.bodySmall,
              ),
              // `Fmt.cnpj`, e não `Masks.cnpj`: aquela é máscara de digitação e
              // devolve um `TextInputFormatter`, que não serve para exibir.
              Text('${S.cnpj}: ${Fmt.cnpj(club.cnpj)}', style: theme.textTheme.bodySmall),
              Text(club.address, style: theme.textTheme.bodySmall),
              const SizedBox(height: AppSpacing.s8),
              AppButton(
                key: AdminKeys.copyPublicLinkButton,
                label: S.adminCopyPublicLink,
                variant: AppButtonVariant.outline,
                leadingIcon: AppIcons.link.regular,
                onPressed: () => unawaited(_copyLink(context, club.slug)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _copyLink(BuildContext context, String slug) async {
    await copyToClipboard(
      context,
      Routes.shareLink(AppConfig.publicHost, slug),
      successMessage: S.adminLinkCopied,
    );
  }
}

class _Situation extends ConsumerWidget {
  const _Situation({required this.detail, required this.clubId});

  final AdminClubDetail detail;
  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final blocked = detail.club.isBlocked;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(S.adminSituationTitle),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            0,
            AppSpacing.s16,
            AppSpacing.s8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Em palavra, nunca só em cor.
              ValueSwitcher(
                valueKey: blocked,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: AppSpacing.s8,
                  children: [
                    AppIcon(
                      blocked ? AppIcons.lock.regular : AppIcons.lockOpen.regular,
                      tone: blocked ? AppTone.danger : null,
                      role: AppIconRole.accent,
                    ),
                    Flexible(child: Text(blocked ? S.blocked : S.active, style: theme.textTheme.bodyLarge)),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.s8),
              AppButton(
                key: AdminKeys.blockButton,
                label: blocked ? S.unblockClub : S.blockClub,
                variant: blocked ? AppButtonVariant.outline : AppButtonVariant.danger,
                onPressed: () => unawaited(_toggle(context, ref, blocked: blocked)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _toggle(BuildContext context, WidgetRef ref, {required bool blocked}) async {
    Result<void>? result;
    final confirmed = await confirmAction(
      context,
      title: blocked ? S.unblockClub : S.blockClub,
      message: blocked
          ? 'O clube volta a lançar e o ranking volta ao ar.'
          : 'Ninguém do clube conseguirá lançar e o ranking sai do ar. '
                'Nenhum dado é apagado.',
      confirmLabel: S.confirm,
      destructive: !blocked,
      onConfirm: () async =>
          result = await ref.read(adminRepositoryProvider).setBlocked(clubId: clubId, blocked: !blocked),
    );
    if (!confirmed || !context.mounted) return;

    switch (result!) {
      case Success():
        // Os dois: esta tela e a lista atrás, que mostra o mesmo estado. Sem o
        // segundo, voltar para `/admin` mostraria a situação antiga.
        ref
          ..invalidate(adminClubDetailProvider(clubId))
          ..invalidate(adminClubsProvider);
      case Failed(:final failure):
        showProblem(context, failure.message);
    }
  }
}

class _ClosedYears extends ConsumerWidget {
  const _ClosedYears({required this.detail, required this.clubId});

  final AdminClubDetail detail;
  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final years = detail.closedYears;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(S.adminClosedYears),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.s16,
            0,
            AppSpacing.s16,
            AppSpacing.s8,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                years.isEmpty ? S.adminNoClosedYear : years.map((year) => year.label).join(' · '),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.s8),
              AppButton(
                key: AdminKeys.reopenYearButton,
                label: S.reopenYear,
                variant: AppButtonVariant.outline,
                // **Desabilitado quando não há ano encerrado.** Oferecer a ação
                // levaria a uma escrita que não afeta linha nenhuma e não
                // avisa — o administrador acharia que reabriu.
                onPressed: years.isEmpty ? null : () => unawaited(_reopen(context, ref, years)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _reopen(BuildContext context, WidgetRef ref, List<LionsYear> years) async {
    final year = await showAppBottomSheet<LionsYear>(
      context,
      builder: (context) => SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: AppSpacing.s16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSpacing.s16),
              child: AppSheetHeader(title: S.reopenYear),
            ),
            for (final year in years)
              AppListTile(
                key: AdminKeys.reopenYearOption(year.startYear),
                title: year.label,
                onTap: () => Navigator.of(context).pop(year),
              ),
          ],
        ),
      ),
    );
    if (year == null || !context.mounted) return;

    Result<void>? result;
    final confirmed = await confirmAction(
      context,
      title: S.reopenYear,
      message:
          'Reabrir ${year.label} permite alterar um resultado já apurado. '
          'A reabertura fica registrada e aparece no ranking.',
      confirmLabel: S.confirm,
      destructive: true,
      onConfirm: () async => result = await ref.read(adminRepositoryProvider).reopenYear(clubId: clubId, year: year),
    );
    if (!confirmed || !context.mounted) return;

    switch (result!) {
      case Success():
        ref.invalidate(adminClubDetailProvider(clubId));
      case Failed(:final failure):
        showProblem(context, failure.message);
    }
  }
}
