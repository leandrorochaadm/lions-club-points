import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/app_scaffold.dart';
import 'package:lions_club_points/core/ui/async_view.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/members/presentation/widgets/member_name_dialog.dart';
import 'package:tekton_core/tekton_core.dart'
    show
        AppButton,
        AppButtonVariant,
        AppFab,
        AppIcons,
        AppListTile,
        AppSizes,
        AppSpacing,
        HairlineDivider,
        Reveal,
        StaggeredEntrance,
        ThemeContext;

/// Lista de associados: quem está na disputa e quem saiu.
class MembersPage extends ConsumerWidget {
  const MembersPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final club = ref.watch(currentClubProvider);
    final clubId = club.value?.id;

    return AppScaffold(
      title: S.membersTitle,
      // REQ-105: a tab of the board bar has no back arrow.
      showBack: false,
      // Creating a record is always a floating button (rule 16 of `CLAUDE.md`).
      floatingActionButton: AppFab.extended(
        key: MembersPageKeys.addButton,
        icon: AppIcons.userAdd.regular,
        label: S.newMember,
        onPressed: clubId == null ? null : () => addMemberDialog(context, ref, clubId),
      ),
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
        padding: const EdgeInsets.all(AppSpacing.s16),
        child: AppButton(
          key: MembersPageKeys.pasteButton,
          variant: AppButtonVariant.outline,
          expand: true,
          onPressed: () => context.go(Routes.pasteMembers),
          label: S.pasteNameList,
        ),
      ),
    );
  }
}

class _MembersList extends StatelessWidget {
  const _MembersList({required this.members});

  final List<Member> members;

  @override
  Widget build(BuildContext context) {
    if (members.isEmpty) {
      return EmptyView(
        key: MembersPageKeys.emptyPasteAction,
        icon: AppIcons.users.regular,
        title: S.membersEmptyTitle,
        hint: S.membersEmptyHint,
        actionLabel: S.pasteNameList,
        onAction: () => context.go(Routes.pasteMembers),
      );
    }

    final active = members.where((member) => member.active).toList()..sort((a, b) => a.fullName.compareTo(b.fullName));
    final out = members.where((member) => !member.active).toList()..sort((a, b) => a.fullName.compareTo(b.fullName));
    var index = 0;

    return ListView(
      key: MembersPageKeys.list,
      // Keeps the last member clear of the floating button.
      padding: const EdgeInsets.only(bottom: AppSizes.fab + AppSpacing.s16),
      children: [
        Reveal(
          id: 'members-summary',
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.s16),
            child: Text(
              S.membersSummary(active.length, out.length),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ),
        const HairlineDivider(),
        for (final member in active) _MemberRow(member: member, index: index++),
        if (out.isNotEmpty) ...[
          Reveal(
            id: 'members-out',
            delay: context.motion.staggerInterval,
            child: const SectionHeader(S.outOfDisputeGroup),
          ),
          for (final member in out) _MemberRow(member: member, index: index++),
        ],
      ],
    );
  }
}

/// One member: the name and an arrow; the actions on the member are on the member screen.
class _MemberRow extends StatelessWidget {
  const _MemberRow({required this.member, required this.index});

  final Member member;
  final int index;

  @override
  Widget build(BuildContext context) => StaggeredEntrance(
    index: index,
    enabled: true,
    child: AppListTile(
      key: MembersPageKeys.tile(member.id),
      // Quem saiu leva a palavra ao lado do nome: a informação não pode
      // depender só da seção em que a linha está.
      title: member.active ? member.fullName : '${member.fullName} ${S.leftClub}',
      trailing: Icon(AppIcons.chevronRight.regular),
      // `push`, not `go`: the back arrow of the member screen returns to this list.
      onTap: () => context.push(Routes.toMemberStatement(member.id)),
    ),
  );
}
