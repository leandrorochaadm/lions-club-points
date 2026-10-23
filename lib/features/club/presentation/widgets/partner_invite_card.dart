import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/pocketbase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/observability/app_event.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/copy_to_clipboard.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';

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
  const PartnerInviteCard({required this.club, super.key});

  final Club club;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invite = ref.watch(partnerInviteProvider);

    return AsyncView(
      value: invite,
      onRetry: () => ref.invalidate(partnerInviteProvider),
      // Enquanto carrega, um cartão vazio: um esqueleto de lista aqui empurraria
      // as duas seções de cargo para fora da tela a cada atualização.
      loading: const SizedBox.shrink(),
      data: (invite) => _Card(invite: invite, club: club),
    );
  }
}

class _Card extends ConsumerWidget {
  const _Card({required this.invite, required this.club});

  final PartnerInvite? invite;
  final Club club;

  Future<void> _copy(BuildContext context, WidgetRef ref) async {
    final current = invite;
    if (current == null) return;

    final message = ref.read(buildInviteMessageProvider)(
      role: current.role,
      clubName: club.name,
      link: Routes.toInvite(AppConfig.publicHost, current.code),
      expiresAt: current.expiresAt,
    );
    await copyToClipboard(context, message, successMessage: S.inviteCopied);
  }

  Future<void> _issue(BuildContext context, WidgetRef ref) async {
    final result = await ref.read(manageAccessProvider).issuePartnerInvite(club);
    if (!context.mounted) return;

    switch (result) {
      case Success():
        // Primeira etapa do funil de ativação: o convite existe. **O código
        // nunca vai junto** — ele é credencial.
        ref.read(telemetryProvider).track(AppEvent.inviteGenerated);
        // O convite anterior foi revogado no servidor; sem invalidar, o cartão
        // continuaria oferecendo um código que já não serve.
        ref.invalidate(partnerInviteProvider);
      case Failed(:final failure):
        showDone(context, failure.message);
    }
  }

  Future<void> _revoke(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmAction(
      context,
      title: S.revokeInvite,
      message: S.partnerInviteTitle,
      confirmLabel: S.confirm,
    );
    if (!confirmed || !context.mounted) return;

    final result = await ref.read(manageAccessProvider).revokePartnerInvite(club);
    if (!context.mounted) return;

    switch (result) {
      case Success():
        ref.invalidate(partnerInviteProvider);
      case Failed(:final failure):
        showDone(context, failure.message);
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

    return Card(
      key: PartnerInviteKeys.card,
      margin: const EdgeInsets.all(AppTheme.screenPadding),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.space16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(S.partnerInviteTitle, style: theme.textTheme.titleSmall),
            const SizedBox(height: AppTheme.space8),
            Text(switch ((pending, expired)) {
              (true, _) => S.partnerInvitePending,
              (_, true) => S.partnerInviteExpired,
              _ => S.partnerInviteNone,
            }, style: theme.textTheme.bodySmall),
            // Só onde há link a copiar. Sem convite pendente não há o que
            // confundir, e o aviso viraria ruído permanente na tela.
            if (pending) ...[
              const SizedBox(height: AppTheme.space8),
              Text(
                S.inviteIsPersonal,
                style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.error),
              ),
            ],
            const SizedBox(height: AppTheme.space12),
            Wrap(
              spacing: AppTheme.space8,
              runSpacing: AppTheme.space8,
              children: [
                if (pending) ...[
                  ElevatedButton.icon(
                    key: PartnerInviteKeys.copyButton,
                    onPressed: () => _copy(context, ref),
                    icon: const Icon(Icons.copy),
                    label: const Text(S.copyInvite),
                  ),
                  TextButton(
                    key: PartnerInviteKeys.revokeButton,
                    onPressed: () => _revoke(context, ref),
                    child: const Text(S.revokeInvite),
                  ),
                ] else
                  OutlinedButton(
                    key: PartnerInviteKeys.issueButton,
                    onPressed: () => _issue(context, ref),
                    child: const Text(S.issueInvite),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
