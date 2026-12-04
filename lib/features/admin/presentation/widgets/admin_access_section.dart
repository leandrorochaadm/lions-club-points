import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/config/app_config.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/copy_to_clipboard.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/access_link/presentation/widgets/admin_access_link_button.dart';
import 'package:lions_club_points/features/admin/domain/entities/admin_club_detail.dart';
import 'package:lions_club_points/features/admin/presentation/providers/admin_providers.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/domain/entities/partner_invite.dart';
import 'package:lions_club_points/features/club/domain/usecases/build_invite_message.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

/// Um cargo do clube, na tela do administrador.
///
/// Duas formas conforme o cargo esteja ocupado ou vago — e as ações de socorro
/// são diferentes em cada caso, porque o problema é outro: com alguém no cargo,
/// devolve-se ou revoga-se o acesso; sem ninguém, emite-se um convite.
class AdminAccessSection extends ConsumerWidget {
  const AdminAccessSection({
    required this.role,
    required this.detail,
    required this.clubId,
    super.key,
  });

  final ClubRole role;
  final AdminClubDetail detail;
  final String clubId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final access = detail.accessFor(role);

    // Pendente e vencido são estados diferentes, e quem os separa é a
    // entidade — a mesma regra que o cartão do clube consulta. A tela só
    // pergunta.
    final now = ref.watch(nowProvider);
    final invite = _hasPendingInvite ? detail.pendingPartnerInvite : null;
    final pending = invite != null && invite.isPending(now) ? invite : null;
    final expired = invite != null && invite.isExpired(now) ? invite : null;

    if (access == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(role.label.toUpperCase()),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTheme.screenPadding,
              0,
              AppTheme.screenPadding,
              AppTheme.space8,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(S.adminNoAccess, style: theme.textTheme.bodySmall),
                if (pending != null) ...[
                  const SizedBox(height: AppTheme.space4),
                  Text(S.adminPartnerInvitePending, style: theme.textTheme.bodySmall),
                  // **Qual** convite, e não só que existe um. Sem isto, a única
                  // ação possível era emitir outro — que revoga o anterior —, e
                  // socorrer um clube cujo dirigente já mandou o link
                  // significava quebrar o link que estava a caminho.
                  Text(
                    pending.expiresAt == null
                        ? S.adminPartnerInviteCodeNoDeadline(pending.code)
                        : S.adminPartnerInviteCode(pending.code, Fmt.date(pending.expiresAt!)),
                    style: theme.textTheme.bodySmall,
                  ),
                ] else if (expired != null) ...[
                  const SizedBox(height: AppTheme.space4),
                  Text(S.adminPartnerInviteExpired, style: theme.textTheme.bodySmall),
                ],
                const SizedBox(height: AppTheme.space8),
                Wrap(
                  spacing: AppTheme.space8,
                  runSpacing: AppTheme.space8,
                  children: [
                    // Copiar vem antes de emitir: com um convite bom em
                    // circulação, reenviá-lo é o que resolve na maioria das
                    // vezes, e emitir outro é a exceção.
                    if (pending != null)
                      OutlinedButton.icon(
                        key: AdminKeys.copyPartnerButton(role.value),
                        onPressed: () => _copyInvite(context, pending),
                        icon: const Icon(Icons.copy),
                        label: const Text(S.copyInvite),
                      ),
                    OutlinedButton(
                      key: AdminKeys.issuePartnerButton(role.value),
                      onPressed: () => _issueInvite(context, ref),
                      child: Text(_hasPendingInvite ? S.adminReissuePartner : S.adminInvitePartner),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(role.label.toUpperCase()),
        ListTile(
          key: AdminKeys.accessTile(role.value),
          contentPadding: const EdgeInsets.only(
            left: AppTheme.screenPadding,
            right: AppTheme.space4,
          ),
          title: Text(access.memberName, style: theme.textTheme.bodyLarge),
          subtitle: access.identity == null ? null : Text(access.identity!, style: theme.textTheme.bodySmall),
          trailing: PopupMenuButton<String>(
            key: AdminKeys.accessMenu(role.value),
            onSelected: (value) =>
                value == 'restore' ? _restoreAccess(context, ref, access) : _revokeAccess(context, ref, access),
            itemBuilder: (context) => [
              PopupMenuItem(
                key: AdminKeys.restoreAccessOption(role.value),
                value: 'restore',
                child: const Text(S.restoreAccess),
              ),
              PopupMenuItem(
                key: AdminKeys.revokeAccessOption(role.value),
                value: 'revoke',
                child: const Text(S.revokeAccess),
              ),
            ],
          ),
        ),
        // REQ-072
        Padding(
          padding: const EdgeInsets.fromLTRB(AppTheme.screenPadding, 0, AppTheme.screenPadding, AppTheme.space8),
          child: AdminAccessLinkButton(
            clubId: clubId,
            role: role,
            memberId: access.memberId,
            memberName: access.memberName,
            clubName: detail.club.name,
          ),
        ),
      ],
    );
  }

  bool get _hasPendingInvite => detail.pendingPartnerInvite?.role == role;

  /// Reenvia o convite que já existe, sem emitir outro.
  ///
  /// A mensagem é a mesma de `_issueInvite` e a mesma que o clube manda —
  /// montá-la de outro jeito aqui faria o convidado receber duas explicações
  /// diferentes do mesmo convite, conforme quem clicou.
  Future<void> _copyInvite(BuildContext context, PartnerInvite invite) async {
    const buildMessage = BuildInviteMessage();
    await copyToClipboard(
      context,
      buildMessage(
        role: invite.role,
        clubName: detail.club.name,
        link: Routes.toInvite(AppConfig.publicHost, invite.code),
        expiresAt: invite.expiresAt,
      ),
      successMessage: S.inviteCopied,
    );
  }

  /// Emite o convite do cargo vago e sai com a mensagem pronta para colar.
  ///
  /// A mensagem é a do convite de parceiro — a mesma que o clube manda quando
  /// convida sozinho —, porque é isso que ela é: o clube já existe e o cargo
  /// tem nome. Não é a mensagem de fundação.
  Future<void> _issueInvite(BuildContext context, WidgetRef ref) async {
    if (_hasPendingInvite) {
      final confirmed = await confirmAction(
        context,
        title: S.adminReissuePartner,
        message: S.adminPartnerInviteReplaced,
        confirmLabel: S.confirm,
      );
      if (!confirmed || !context.mounted) return;
    }

    final result = await ref.read(adminRepositoryProvider).issuePartnerInvite(clubId: clubId, role: role);
    if (!context.mounted) return;

    switch (result) {
      case Success(value: final invite):
        const buildMessage = BuildInviteMessage();
        // **A invalidação vem antes da cópia, e a ordem é o conserto.** O
        // convite já existe no banco neste ponto; deixar a atualização da tela
        // depender do que acontece na área de transferência é o que fazia a
        // lista mentir quando o navegador recusava.
        ref.invalidate(adminClubDetailProvider(clubId));
        await copyToClipboard(
          context,
          buildMessage(
            role: invite.role,
            clubName: detail.club.name,
            link: Routes.toInvite(AppConfig.publicHost, invite.code),
            expiresAt: invite.expiresAt,
          ),
          successMessage: S.inviteCopied,
        );
      case Failed(:final failure):
        showDone(context, failure.message);
    }
  }

  /// Aponta o cargo para outro associado, reaproveitando a conta que já existe.
  ///
  /// É o socorro para quando as duas pessoas do clube perderam o acesso e não
  /// há quem resolva de dentro.
  Future<void> _restoreAccess(BuildContext context, WidgetRef ref, AdminAccess access) async {
    final member = await _pickMember(context, detail.members);
    if (member == null || !context.mounted) return;

    final confirmed = await confirmAction(
      context,
      title: S.restoreAccessQuestion(role.label.toLowerCase()),
      message: S.restoreAccessWarning,
      confirmLabel: S.confirm,
    );
    if (!confirmed || !context.mounted) return;

    final result = await ref
        .read(adminRepositoryProvider)
        .restoreAccess(
          clubId: clubId,
          role: role,
          memberId: member.id,
          authUserId: access.authUserId,
        );
    if (!context.mounted) return;

    switch (result) {
      case Success():
        ref.invalidate(adminClubDetailProvider(clubId));
      case Failed(:final failure):
        showDone(context, failure.message);
    }
  }

  /// Tira o acesso de quem ocupa o cargo.
  ///
  /// O aviso é obrigatório e diz as duas consequências que não são óbvias: a
  /// pessoa continua fora do ranking do ano, e nada é apagado.
  Future<void> _revokeAccess(BuildContext context, WidgetRef ref, AdminAccess access) async {
    final confirmed = await confirmAction(
      context,
      title: S.revokeAccessQuestion(access.memberName),
      message: S.revokeAccessWarning,
      confirmLabel: S.confirm,
      destructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final result = await ref.read(adminRepositoryProvider).revokeAccess(clubId: clubId, role: role);
    if (!context.mounted) return;

    switch (result) {
      case Success():
        ref.invalidate(adminClubDetailProvider(clubId));
      case Failed(:final failure):
        showDone(context, failure.message);
    }
  }
}

/// Escolhe o associado que passa a ocupar o cargo.
Future<Member?> _pickMember(BuildContext context, List<Member> members) {
  final sorted = [...members]..sort((a, b) => a.fullName.compareTo(b.fullName));

  return showDialog<Member>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text(S.restoreAccess),
      children: [
        for (final member in sorted)
          SimpleDialogOption(
            key: AdminKeys.memberOption(member.id),
            onPressed: () => Navigator.of(context).pop(member),
            child: Text(member.fullName),
          ),
      ],
    ),
  );
}
