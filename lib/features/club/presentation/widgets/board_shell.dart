import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/theme/lions_sizes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/presentation/board_tab.dart';
import 'package:lions_club_points/features/club/presentation/board_tab_label.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppIcons, AppNavDestination, AppNavigationBar;

/// Bottom bar around every screen of the board in `/clube/...`.
// REQ-105
class BoardShell extends ConsumerWidget {
  const BoardShell({required this.location, required this.child, this.onTabSelected, super.key});

  /// Path of the screen in [child]; it decides the marked tab.
  final String location;
  final Widget child;

  /// Called with the index of the tapped tab; without it, the tap goes to the root of the tab.
  ///
  /// The router passes `StatefulNavigationShell.goBranch`, which keeps each tab alive.
  final ValueChanged<int>? onTabSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // REQ-105: loading or failing shows no badge, as the count card.
    final pending = ref.watch(pendingApprovalsProvider);
    final total = pending.hasError ? 0 : pending.value?.totalCount ?? 0;
    return Scaffold(
      body: child,
      // The motion is the one of `AppNavigationBar`: indicator, icon swap, badge count and vibration on change.
      bottomNavigationBar: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: LionsSizes.maxContentWidth),
          child: _bar(context, total),
        ),
      ),
    );
  }

  Widget _bar(BuildContext context, int pendingTotal) => AppNavigationBar(
    key: BoardShellKeys.bar,
    selectedIndex: BoardTab.fromLocation(location).index,
    onSelected: onTabSelected ?? (index) => context.go(BoardTab.values[index].location),
    destinations: [for (final tab in BoardTab.values) _destination(tab, pendingTotal)],
  );

  AppNavDestination _destination(BoardTab tab, int pendingTotal) {
    final (key, icon) = switch (tab) {
      BoardTab.pendingApprovals => (BoardShellKeys.pendingApprovals, AppIcons.userCheck),
      BoardTab.activities => (BoardShellKeys.activities, AppIcons.calendar),
      BoardTab.members => (BoardShellKeys.members, AppIcons.users),
      BoardTab.ranking => (BoardShellKeys.ranking, AppIcons.ranking),
      BoardTab.profile => (BoardShellKeys.profile, AppIcons.user),
    };
    return AppNavDestination(
      key: key,
      icon: icon.regular,
      selectedIcon: icon.fill,
      label: tab.label,
      // REQ-105: the total of pending approvals; zero shows no badge.
      badgeCount: tab == BoardTab.pendingApprovals ? pendingTotal : 0,
    );
  }
}
