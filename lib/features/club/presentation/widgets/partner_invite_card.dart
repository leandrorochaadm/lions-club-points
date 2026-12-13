import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/copy_to_clipboard.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppButton, AppButtonVariant, AppCard, AppIcons, AppSpacing, Reveal, ThemeContext;

/// O convite do outro dirigente, na tela de acessos.
///
/// **Substitui o botão "conceder acesso".** Ele criava a conta da outra pessoa
/// na hora, com o WhatsApp dela como senha, e o presidente tinha de comunicar
/// uma credencial. Aqui ele copia um link, e quem o recebe escolhe a própria
/// senha.
///
/// Três estados, e cada um oferece a ação que resolve: pendente (copiar de novo
/// ou cancelar), vencido (emitir outro) e nenhum (convidar).
class PartnerInviteCard extends ConsumerWidget {
  const PartnerInviteCard({required this.clubName, super.key});

  final String clubName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invite = ref.watch(partnerInviteProvider);

    return AsyncView(
      value: invite,
      onRetry: () => ref.invalidate(partnerInviteProvider),
      // Enquanto carrega, um cartão vazio: um esqueleto de lista aqui empurraria
      // as duas seções de cargo para fora da tela a cada atualização.
      loading: const SizedBox.shrink(),
      data: (invite) => _Card(invite: invite, clubName: clubName),
    );
  }
}

class _Card extends ConsumerWidget {
  const _Card({required this.invite, required this.clubName});

  final PartnerInvite? invite;
  final String clubName;

  Future<void> _copy(BuildContext context, WidgetRef ref) async {
    final current = invite;
    if (current == null) return;

    final message = ref.read(buildInviteMessageProvider)(
      role: current.role,
      clubName: clubName,
      link: Routes.toInvite(AppConfig.publicHost, current.code),
      expiresAt: current.expiresAt,
    );
    await copyToClipboard(context, message, successMessage: S.inviteCopied);
  }

  Future<void> _issue(BuildContext context, WidgetRef ref) async {
    final result = await ref.read(clubAccessRepositoryProvider).issuePartnerInvite();
    if (!context.mounted) return;

    switch (result) {
      case Success():
        // Primeira etapa do funil de ativação: o convite existe. **O código
        // nunca vai junto** — ele é credencial.
        ref.read(telemetryProvider).track(AppEvent.inviteGenerated);
        // O convite anterior foi revogado no banco; sem invalidar, o cartão
        // continuaria oferecendo um código que já não serve.
        ref.invalidate(partnerInviteProvider);
      case Failed(:final failure):
        showProblem(context, failure.message);
    }
  }

  Future<void> _revoke(BuildContext context, WidgetRef ref) async {
    // The call runs inside the dialog, which stays open and locked until it ends.
    Result<void>? result;
    final confirmed = await confirmAction(
      context,
      title: S.revokeInvite,
      message: S.partnerInviteTitle,
      confirmLabel: S.confirm,
      onConfirm: () async => result = await ref.read(clubAccessRepositoryProvider).revokePartnerInvite(),
    );
    if (!confirmed || !context.mounted) return;

    switch (result!) {
      case Success():
        ref.invalidate(partnerInviteProvider);
      case Failed(:final failure):
        showProblem(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final current = invite;
    final now = ref.watch(nowProvider);

    // Quem decide se está pendente ou vencido é a entidade, não a tela: é
    // regra, e continuaria valendo no papel.
    final pending = current != null && current.isPending(now);
    final expired = current != null && current.isExpired(now);

    return Reveal(
      id: 'partner-invite-card',
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: AppCard(
          key: PartnerInviteKeys.card,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(S.partnerInviteTitle, style: theme.textTheme.titleSmall),
              const SizedBox(height: AppSpacing.s8),
              Text(switch ((pending, expired)) {
                (true, _) => S.partnerInvitePending,
                (_, true) => S.partnerInviteExpired,
                _ => S.partnerInviteNone,
              }, style: theme.textTheme.bodySmall),
              // Só onde há link a copiar. Sem convite pendente não há o que
              // confundir, e o aviso viraria ruído permanente na tela.
              if (pending) ...[
                const SizedBox(height: AppSpacing.s8),
                Text(S.inviteIsPersonal, style: theme.textTheme.bodySmall?.copyWith(color: context.colors.error)),
              ],
              const SizedBox(height: AppSpacing.s12),
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s8,
                children: [
                  if (pending) ...[
                    AppButton(
                      key: PartnerInviteKeys.copyButton,
                      label: S.copyInvite,
                      leadingIcon: AppIcons.copy.regular,
                      expand: false,
                      showSuccess: true,
                      onPressed: () => _copy(context, ref),
                    ),
                    AppButton(
                      key: PartnerInviteKeys.revokeButton,
                      label: S.revokeInvite,
                      variant: AppButtonVariant.dangerText,
                      expand: false,
                      // Not awaited: the button would spin behind the dialog, which already blocks a second tap.
                      onPressed: () {
                        unawaited(_revoke(context, ref));
                      },
                    ),
                  ] else
                    AppButton(
                      key: PartnerInviteKeys.issueButton,
                      label: S.issueInvite,
                      variant: AppButtonVariant.outline,
                      expand: false,
                      onPressed: () => _issue(context, ref),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
