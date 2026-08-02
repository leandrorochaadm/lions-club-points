import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_invite_status.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';

/// Uma linha da lista de convites de fundação.
///
/// **A tela não decide nada aqui.** O estado vem de `invite.statusAt(now)` e as
/// ações de `canCopy`/`canRevoke` — um `if` sobre data ou sobre `revokedAt`
/// neste arquivo seria regra de negócio na camada errada.
class AdminInviteTile extends ConsumerWidget {
  const AdminInviteTile({required this.invite, required this.now, super.key});

  final AdminInvite invite;
  final DateTime now;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final status = invite.statusAt(now);

    return ListTile(
      key: AdminKeys.inviteTile(invite.code),
      contentPadding: const EdgeInsets.only(
        left: AppTheme.screenPadding,
        right: AppTheme.space4,
      ),
      // A anotação é o título porque é o que identifica o convite para quem o
      // emitiu. O código só importa quando não há anotação.
      title: Text(invite.note ?? invite.code, style: theme.textTheme.bodyLarge),
      subtitle: Text(_subtitle(status), style: theme.textTheme.bodySmall),
      isThreeLine: true,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (invite.canCopy(now))
            IconButton(
              key: AdminKeys.inviteCopyButton(invite.code),
              onPressed: () => _copy(context, ref),
              icon: const Icon(Icons.copy),
              tooltip: S.copyInvite,
            ),
          if (invite.canRevoke(now))
            IconButton(
              key: AdminKeys.inviteRevokeButton(invite.code),
              onPressed: () => _revoke(context, ref),
              icon: const Icon(Icons.block),
              tooltip: S.revokeFounderInvite,
            ),
        ],
      ),
    );
  }

  /// Código, estado **em palavra** e — só no pendente — a data do vencimento.
  ///
  /// O estado nunca é dito só por cor: quem enxerga mal, ou lê a tela no sol,
  /// precisa da palavra.
  String _subtitle(AdminInviteStatus status) {
    final label = switch (status) {
      AdminInviteStatus.pending => S.founderPending,
      AdminInviteStatus.expired => S.founderExpired,
      AdminInviteStatus.revoked => S.founderRevoked,
      AdminInviteStatus.claimed => S.founderClaimed,
      AdminInviteStatus.founded => S.founderFounded(invite.clubName ?? ''),
    };

    final deadline = status == AdminInviteStatus.pending && invite.expiresAt != null
        ? ' · ${S.founderExpiresOn(Fmt.date(invite.expiresAt!))}'
        : '';

    final person = invite.personName == null ? '' : '\n${invite.personName}';

    return '${invite.code}\n$label$deadline$person';
  }

  Future<void> _copy(BuildContext context, WidgetRef ref) async {
    final message = ref.read(buildFounderInviteMessageProvider)(
      link: Routes.toInvite(AppConfig.publicHost, invite.code),
      expiresAt: invite.expiresAt,
    );
    await Clipboard.setData(ClipboardData(text: message));
    if (context.mounted) showDone(context, S.founderInviteCopied);
  }

  Future<void> _revoke(BuildContext context, WidgetRef ref) async {
    final confirmed = await confirmAction(
      context,
      title: S.revokeFounderInvite,
      message: S.revokeFounderInviteWarning,
      confirmLabel: S.confirm,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final result = await ref.read(adminRepositoryProvider).revokeFounderInvite(invite.code);
    if (!context.mounted) return;

    switch (result) {
      case Success():
        ref.invalidate(adminInvitesProvider);
      case Failed(:final failure):
        showDone(context, failure.message);
    }
  }
}
