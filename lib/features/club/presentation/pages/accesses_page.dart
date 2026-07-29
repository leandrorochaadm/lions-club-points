import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/club/domain/entities/club_access.dart';
import 'package:lions_club_points/features/club/domain/entities/club_role.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Quem tem acesso ao clube.
///
/// Só duas pessoas lançam. Na virada da diretoria, o acesso passa por aqui —
/// sem depender do administrador da plataforma.
class AccessesPage extends ConsumerWidget {
  const AccessesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider);

    return AppScaffold(
      title: S.accessTitle,
      body: AsyncView(
        value: club,
        onRetry: () => ref.invalidate(currentClubProvider),
        data: (club) {
          final accesses = ref.watch(clubAccessesProvider(club.id));
          final members = ref.watch(clubMembersProvider(club.id));

          return AsyncView(
            value: accesses,
            onRetry: () => ref.invalidate(clubAccessesProvider(club.id)),
            data: (accesses) => ListView(
              children: [
                for (final role in ClubRole.values)
                  _RoleSection(
                    role: role,
                    access: accesses
                        .where((access) => access.role == role)
                        .firstOrNull,
                    members: members.value ?? const [],
                    clubId: club.id,
                  ),
                const Divider(),
                const Footnote(S.accessFootnote),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _RoleSection extends ConsumerWidget {
  const _RoleSection({
    required this.role,
    required this.access,
    required this.members,
    required this.clubId,
  });

  final ClubRole role;
  final ClubAccess? access;
  final List<Member> members;
  final String clubId;

  /// Troca a pessoa que ocupa o cargo.
  ///
  /// O aviso antes de confirmar é requisito: o associado escolhido **sai do
  /// ranking** e não concorre ao prêmio do ano, embora as presenças dele
  /// continuem sendo registradas. Ninguém deve descobrir isso depois.
  Future<void> _changePerson(BuildContext context, WidgetRef ref) async {
    final member = await _pickMember(context, members);
    if (member == null || !context.mounted) return;

    final confirmed = await confirmAction(
      context,
      title: S.grantAccessQuestion(role.label.toLowerCase(), member.fullName),
      message: S.grantAccessWarning(member.fullName),
      confirmLabel: S.confirm,
    );
    if (!confirmed || !context.mounted) return;

    final current = access;
    if (current == null) {
      showDone(context, 'Peça à pessoa que entre uma vez para criar o acesso.');
      return;
    }

    final result = await ref
        .read(clubAccessRepositoryProvider)
        .transfer(
          accessId: current.id,
          memberId: member.id,
          authUserId: current.authUserId,
        );
    if (!context.mounted) return;

    switch (result) {
      case Success():
        ref
          ..invalidate(clubAccessesProvider(clubId))
          // O mandato mudou: quem saiu volta a concorrer, quem entrou sai.
          ..invalidate(clubRankingProvider);
      case Failed(:final failure):
        showDone(context, failure.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final current = access;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(role.label.toUpperCase()),
        if (current == null)
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.screenPadding,
              vertical: AppTheme.space8,
            ),
            child: Text(S.noAccessYet, style: theme.textTheme.bodySmall),
          )
        else
          ListTile(
            title: Text(current.memberName, style: theme.textTheme.bodyLarge),
            subtitle: current.identity == null
                ? null
                : Text(current.identity!, style: theme.textTheme.bodySmall),
            trailing: PopupMenuButton<String>(
              onSelected: (value) async {
                if (value == 'change') {
                  await _changePerson(context, ref);
                  return;
                }
                // Sem envio de e-mail nesta versão, a redefinição depende de um
                // recurso administrativo que o cliente não pode chamar. O
                // repositório recusa com a mensagem certa em vez de fingir.
                final result = await ref
                    .read(clubAccessRepositoryProvider)
                    .resetPassword(
                      authUserId: current.authUserId,
                      newPassword: '',
                    );
                if (!context.mounted) return;
                if (result case Failed(:final failure)) {
                  showDone(context, failure.message);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'change',
                  child: Text(S.changePerson),
                ),
                const PopupMenuItem(
                  value: 'reset',
                  child: Text(S.resetPassword),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Escolhe o associado que passa a ocupar o cargo.
Future<Member?> _pickMember(BuildContext context, List<Member> members) {
  final sorted = [...members.where((member) => member.active)]
    ..sort((a, b) => a.fullName.compareTo(b.fullName));

  return showDialog<Member>(
    context: context,
    builder: (context) => SimpleDialog(
      title: const Text(S.changePerson),
      children: [
        for (final member in sorted)
          SimpleDialogOption(
            onPressed: () => Navigator.of(context).pop(member),
            child: Text(member.fullName),
          ),
      ],
    ),
  );
}
