import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/theme/lions_sizes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/member_access/presentation/member_tab.dart';
import 'package:lions_club_points/features/member_access/presentation/member_tab_label.dart';
import 'package:tekton_core/tekton_core.dart' show AppIcons, AppNavDestination, AppNavigationBar;

/// Bottom bar around every screen of the signed-in member.
// REQ-088
class MemberShell extends StatelessWidget {
  const MemberShell({required this.location, required this.child, this.onTabSelected, super.key});

  /// Path of the screen in [child]; it decides the marked tab.
  final String location;
  final Widget child;

  /// Called with the index of the tapped tab; without it, the tap goes to the root of the tab.
  ///
  /// The router passes `StatefulNavigationShell.goBranch`, which keeps each tab alive.
  final ValueChanged<int>? onTabSelected;

  /// Whether there is a [MemberShell] above [context].
  static bool isAround(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_MemberShellScope>() != null;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: _MemberShellScope(child: child),
    // The motion is the one of `AppNavigationBar`: indicator, outline/filled icon swap and vibration on change.
    bottomNavigationBar: Align(
      alignment: Alignment.topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: LionsSizes.maxContentWidth),
        child: _bar(context),
      ),
    ),
  );

  Widget _bar(BuildContext context) => AppNavigationBar(
    key: MemberShellKeys.bar,
    selectedIndex: MemberTab.fromLocation(location).index,
    onSelected: onTabSelected ?? (index) => context.go(MemberTab.values[index].location),
    destinations: [for (final tab in MemberTab.values) _destination(tab)],
  );

  AppNavDestination _destination(MemberTab tab) {
    final (key, icon) = switch (tab) {
      MemberTab.ranking => (MemberShellKeys.ranking, AppIcons.ranking),
      MemberTab.attendance => (MemberShellKeys.attendance, AppIcons.calendarCheck),
      MemberTab.statement => (MemberShellKeys.statement, AppIcons.receipt),
      MemberTab.profile => (MemberShellKeys.profile, AppIcons.user),
    };
    return AppNavDestination(key: key, icon: icon.regular, selectedIcon: icon.fill, label: tab.label);
  }
}

class _MemberShellScope extends InheritedWidget {
  const _MemberShellScope({required super.child});

  @override
  bool updateShouldNotify(_MemberShellScope oldWidget) => false;
}
