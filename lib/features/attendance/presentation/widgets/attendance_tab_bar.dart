import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab_label.dart';
import 'package:tekton_core/tekton_core.dart' show AppIcons, AppSegmentedControl, AppSpacing;

/// Wide strip on top of both parts of the Presença tab: marks the chosen part and leads to the other one.
// REQ-088
class AttendanceTabBar extends StatelessWidget {
  const AttendanceTabBar({required this.selected, super.key});

  final AttendanceTab selected;

  @override
  Widget build(BuildContext context) => Padding(
    key: AttendanceTabKeys.bar,
    padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16, vertical: AppSpacing.s8),
    child: AppSegmentedControl<AttendanceTab>(
      options: AttendanceTab.values,
      selected: selected,
      labelOf: (tab) => tab.label,
      iconOf: _iconOf,
      onChanged: (tab) => context.go(tab.location),
    ),
  );

  IconData _iconOf(AttendanceTab tab) {
    final pair = switch (tab) {
      AttendanceTab.mark => AppIcons.userCheck,
      AttendanceTab.mine => AppIcons.checklist,
    };
    return tab == selected ? pair.fill : pair.regular;
  }
}
