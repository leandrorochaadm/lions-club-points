import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/members/presentation/widgets/member_name_dialog.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';

/// Lista de associados: quem está na disputa e quem saiu.
class MembersPage extends ConsumerWidget {
  const MembersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider);

    return AppScaffold(
      title: S.membersTitle,
      actions: [
        Consumer(
          builder: (context, ref, _) => IconButton(
            key: MembersPageKeys.addButton,
            icon: const Icon(Icons.add),
            tooltip: S.add,
            onPressed: () async {
              final club = ref.read(currentClubProvider).value;
              if (club == null) return;
              await addMemberDialog(context, ref, club);
            },
          ),
        ),
      ],
      body: AsyncView(
        key: MembersPageKeys.clubAsyncView,
        value: club,
        onRetry: () => ref.invalidate(currentClubProvider),
        data: (club) {
          final members = ref.watch(clubMembersProvider(club.id));
          return AsyncView(
            key: MembersPageKeys.listAsyncView,
            value: members,
            onRetry: () => ref.invalidate(clubMembersProvider(club.id)),
            data: (members) => _MembersList(members: members),
          );
        },
      ),
      bottomBar: Padding(
        padding: const EdgeInsets.all(AppTheme.screenPadding),
        child: OutlinedButton(
          key: MembersPageKeys.pasteButton,
          onPressed: () => context.go(Routes.pasteMembers),
          child: const Text(S.pasteNameList),
        ),
      ),
    );
  }
}

class _MembersList extends ConsumerWidget {
  const _MembersList({required this.members});

  final List<Member> members;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (members.isEmpty) {
      return EmptyView(
        key: MembersPageKeys.emptyPasteAction,
        icon: Icons.people_outline,
        title: S.membersEmptyTitle,
        hint: S.membersEmptyHint,
        actionLabel: S.pasteNameList,
        onAction: () => context.go(Routes.pasteMembers),
      );
    }

    final active = members.where((member) => member.active).toList()..sort((a, b) => a.fullName.compareTo(b.fullName));
    final out = members.where((member) => !member.active).toList()..sort((a, b) => a.fullName.compareTo(b.fullName));

    return ListView(
      key: MembersPageKeys.list,
      children: [
        Padding(
          padding: const EdgeInsets.all(AppTheme.screenPadding),
          child: Text(
            S.membersSummary(active.length, out.length),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const Divider(),
        for (final member in active) _MemberRow(member: member),
        if (out.isNotEmpty) ...[
          const SectionHeader(S.outOfDisputeGroup),
          for (final member in out) _MemberRow(member: member),
        ],
      ],
    );
  }
}

enum _MemberAction { statement, rename, toggle }

class _MemberRow extends ConsumerWidget {
  const _MemberRow({required this.member});

  final Member member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    return ListTile(
      key: MembersPageKeys.tile(member.id),
      title: Text(
        // Quem saiu leva a palavra ao lado do nome: a informação não pode
        // depender só da seção em que a linha está.
        member.active ? member.fullName : '${member.fullName} ${S.leftClub}',
        style: theme.textTheme.bodyLarge,
      ),
      onTap: () => context.go(Routes.toMemberStatement(member.id)),
      trailing: PopupMenuButton<_MemberAction>(
        key: MembersPageKeys.menu(member.id),
        onSelected: (action) async {
          switch (action) {
            case _MemberAction.statement:
              context.go(Routes.toMemberStatement(member.id));
            case _MemberAction.rename:
              final club = ref.read(currentClubProvider).value;
              if (club == null) return;
              await renameMemberDialog(context, ref, club, member);
            case _MemberAction.toggle:
              final club = ref.read(currentClubProvider).value;
              if (club == null) return;
              final result = await ref.read(manageMembersProvider).setActive(club, member, !member.active);
              if (!context.mounted) return;
              switch (result) {
                case Success():
                  ref.invalidate(clubMembersProvider);
                  ref.invalidate(clubRankingProvider);
                case Failed(:final failure):
                  showDone(context, failure.message);
              }
          }
        },
        itemBuilder: (context) => [
          PopupMenuItem(
            key: MembersPageKeys.menuStatement(member.id),
            value: _MemberAction.statement,
            child: const Text(S.viewStatement),
          ),
          PopupMenuItem(
            key: MembersPageKeys.menuRename(member.id),
            value: _MemberAction.rename,
            child: const Text(S.editName),
          ),
          PopupMenuItem(
            key: MembersPageKeys.menuToggle(member.id),
            value: _MemberAction.toggle,
            child: Text(
              member.active ? S.markOutOfDispute : S.bringBackToDispute,
            ),
          ),
        ],
      ),
    );
  }
}
