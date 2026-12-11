import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/widgets.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/members/presentation/providers/member_providers.dart';
import 'package:lions_club_points/features/members/presentation/widgets/member_name_dialog.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppIconPair, AppIcons, ThemeContext;

/// Actions of the menu, in the order they are shown.
enum _MemberAction { accessLink, rename, dispute }

/// "⋮" menu with every action on a member, on the app bar of the member screen. Each item has icon and full text
/// (rule 16 of `CLAUDE.md`).
class MemberActionsMenu extends ConsumerStatefulWidget {
  const MemberActionsMenu({required this.memberId, super.key});

  final String memberId;

  @override
  ConsumerState<MemberActionsMenu> createState() => _MemberActionsMenuState();
}

class _MemberActionsMenuState extends ConsumerState<MemberActionsMenu> {
  /// Locks the dispute item while the change is sent, against a double tap.
  bool _busy = false;

  Member? _member() {
    final club = ref.watch(currentClubProvider).value;
    if (club == null) return null;
    return ref.watch(clubMembersProvider(club.id)).value?.where((member) => member.id == widget.memberId).firstOrNull;
  }

  void _onAction(_MemberAction action, Member? member) {
    switch (action) {
      case _MemberAction.accessLink:
        // REQ-047
        unawaited(context.push(Routes.toMemberAccessLink(widget.memberId)));
      case _MemberAction.rename:
        if (member != null) unawaited(renameMemberDialog(context, ref, member));
      case _MemberAction.dispute:
        if (member != null) unawaited(_toggleDispute(member));
    }
  }

  Future<void> _toggleDispute(Member member) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final result = await ref.read(memberRepositoryProvider).setActive(memberId: member.id, active: !member.active);
      if (!mounted) return;
      switch (result) {
        case Success():
          ref.invalidate(clubMembersProvider);
          ref.invalidate(clubRankingProvider);
        case Failed(:final failure):
          showDone(context, failure.message);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  // The formatter would move the lint exception away from the line it silences.
  // dart format off
  @override
  Widget build(BuildContext context) {
    final member = _member();
    final loaded = member != null;
    return PopupMenuButton<_MemberAction>( // ui-lint: ignore UI028 menu of the app bar, rule 16 of CLAUDE.md
      key: MemberActionsMenuKeys.menu,
      icon: Icon(AppIcons.moreVertical.regular),
      tooltip: S.moreOptions,
      onSelected: (action) => _onAction(action, member),
      itemBuilder: (context) => [
        _item(
          _MemberAction.accessLink,
          MemberActionsMenuKeys.accessLinkItem,
          AppIcons.link,
          const Text(S.accessLinkTitle),
          enabled: true,
        ),
        _item(
          _MemberAction.rename,
          MemberActionsMenuKeys.renameItem,
          AppIcons.edit,
          const Text(S.editName),
          enabled: loaded,
        ),
        _item(
          _MemberAction.dispute,
          MemberActionsMenuKeys.disputeItem,
          member?.active == false ? AppIcons.userAdd : AppIcons.userRemove,
          AnimatedSwitcher(
            duration: context.duration((motion) => motion.fast),
            child: Text(
              member?.active == false ? S.bringBackToDispute : S.markOutOfDispute,
              key: ValueKey(member?.active),
            ),
          ),
          enabled: loaded && !_busy,
        ),
      ],
    );
  }
  // dart format on

  PopupMenuItem<_MemberAction> _item(
    _MemberAction action,
    Key key,
    AppIconPair icon,
    Widget label, {
    required bool enabled,
  }) => PopupMenuItem(
    key: key,
    value: action,
    enabled: enabled,
    child: Row(
      children: [
        Icon(icon.regular),
        const SizedBox(width: AppTheme.space12),
        Flexible(child: label),
      ],
    ),
  );
}
