import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/theme/lions_sizes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/member_access/presentation/member_tab.dart';
import 'package:lions_club_points/features/member_access/presentation/member_tab_label.dart';

/// Bottom bar around every screen of the signed-in member.
// REQ-088
class MemberShell extends StatelessWidget {
  const MemberShell({required this.location, required this.child, super.key});

  /// Path of the screen in [child]; it decides the marked tab.
  final String location;
  final Widget child;

  /// Whether there is a [MemberShell] above [context].
  static bool isAround(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_MemberShellScope>() != null;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: _MemberShellScope(child: child),
    // The only motion is the indicator of the `NavigationBar` itself, with the icon and color change.
    bottomNavigationBar: Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: LionsSizes.maxContentWidth),
        child: _bar(context),
      ),
    ),
  );

  // The formatter would move the lint exception away from the line it silences.
  // dart format off
  Widget _bar(BuildContext context) {
    return NavigationBar( // ui-lint: ignore UI028 AppNavDestination takes no key per tab
      key: MemberShellKeys.bar,
      selectedIndex: MemberTab.fromLocation(location).index,
      // The text is always visible: members are mostly over 50.
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      onDestinationSelected: (index) => context.go(MemberTab.values[index].location),
      destinations: [for (final tab in MemberTab.values) _destination(tab)],
    );
  }
  // dart format on

  NavigationDestination _destination(MemberTab tab) {
    final (key, icon, selectedIcon) = switch (tab) {
      MemberTab.ranking => (
        MemberShellKeys.ranking,
        Icons.leaderboard_outlined, // ui-lint: ignore UI029 icon pair set by the plan
        Icons.leaderboard, // ui-lint: ignore UI029 icon pair set by the plan
      ),
      MemberTab.attendance => (
        MemberShellKeys.attendance,
        Icons.event_available_outlined, // ui-lint: ignore UI029 icon pair set by the plan
        Icons.event_available, // ui-lint: ignore UI029 icon pair set by the plan
      ),
      MemberTab.statement => (
        MemberShellKeys.statement,
        Icons.receipt_long_outlined, // ui-lint: ignore UI029 icon pair set by the plan
        Icons.receipt_long, // ui-lint: ignore UI029 icon pair set by the plan
      ),
      MemberTab.profile => (
        MemberShellKeys.profile,
        Icons.person_outline, // ui-lint: ignore UI029 icon pair set by the plan
        Icons.person, // ui-lint: ignore UI029 icon pair set by the plan
      ),
    };
    return NavigationDestination(key: key, icon: Icon(icon), selectedIcon: Icon(selectedIcon), label: tab.label);
  }
}

class _MemberShellScope extends InheritedWidget {
  const _MemberShellScope({required super.child});

  @override
  bool updateShouldNotify(_MemberShellScope oldWidget) => false;
}
