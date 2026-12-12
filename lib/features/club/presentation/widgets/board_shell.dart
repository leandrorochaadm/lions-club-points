import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/theme/lions_sizes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/club/presentation/board_tab.dart';
import 'package:lions_club_points/features/club/presentation/board_tab_label.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppIconPair, AppIcons, ThemeContext;

/// Bottom bar around every screen of the board in `/clube/...`.
// REQ-105
class BoardShell extends ConsumerWidget {
  const BoardShell({required this.location, required this.child, super.key});

  /// Path of the screen in [child]; it decides the marked tab.
  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // REQ-105: loading or failing shows no badge, as the count card.
    final pending = ref.watch(pendingApprovalsProvider);
    final total = pending.hasError ? 0 : pending.value?.totalCount ?? 0;
    return Scaffold(
      body: child,
      // The motion is the indicator of the `NavigationBar` itself, with the outline/filled icon swap.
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

  // The formatter would move the lint exception away from the line it silences.
  // dart format off
  Widget _bar(BuildContext context, int pendingTotal) {
    final selected = BoardTab.fromLocation(location);
    return NavigationBar( // ui-lint: ignore UI028 AppNavDestination takes no key per tab
      key: BoardShellKeys.bar,
      selectedIndex: selected.index,
      // The text is always visible: members are mostly over 50.
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (index) {
        final tab = BoardTab.values[index];
        if (tab != selected) HapticFeedback.selectionClick();
        context.go(tab.location);
      },
      destinations: [for (final tab in BoardTab.values) _destination(context, tab, pendingTotal)],
    );
  }
  // dart format on

  NavigationDestination _destination(BuildContext context, BoardTab tab, int pendingTotal) {
    final (key, icon) = switch (tab) {
      BoardTab.pendingApprovals => (BoardShellKeys.pendingApprovals, AppIcons.userCheck),
      BoardTab.activities => (BoardShellKeys.activities, AppIcons.calendar),
      BoardTab.members => (BoardShellKeys.members, AppIcons.users),
      BoardTab.ranking => (BoardShellKeys.ranking, AppIcons.ranking),
      BoardTab.profile => (BoardShellKeys.profile, AppIcons.user),
    };
    final withBadge = tab == BoardTab.pendingApprovals;
    return NavigationDestination(
      key: key,
      icon: withBadge ? _PendingBadge(total: pendingTotal, icon: icon, active: false) : Icon(icon.regular),
      selectedIcon: withBadge ? _PendingBadge(total: pendingTotal, icon: icon, active: true) : Icon(icon.fill),
      label: tab.label,
    );
  }
}

/// Icon of the Aprovações tab with the total of pending approvals; no badge with nothing pending.
// REQ-105
class _PendingBadge extends StatelessWidget {
  const _PendingBadge({required this.total, required this.icon, required this.active});

  final int total;
  final AppIconPair icon;
  final bool active;

  @override
  Widget build(BuildContext context) => Badge(
    key: total > 0 ? BoardShellKeys.pendingBadge : null,
    isLabelVisible: total > 0,
    label: AnimatedSwitcher(
      duration: context.duration((motion) => motion.fast),
      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
      child: Text('$total', key: ValueKey(total)),
    ),
    child: Icon(active ? icon.fill : icon.regular),
  );
}
