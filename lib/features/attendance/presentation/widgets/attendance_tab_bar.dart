import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab_label.dart';

/// Wide strip on top of both parts of the Presença tab: marks the chosen part and leads to the other one.
// REQ-088
class AttendanceTabBar extends StatelessWidget {
  const AttendanceTabBar({required this.selected, super.key});

  final AttendanceTab selected;

  // No motion: it is a repeated action, and the change shows in color, filled icon and the touch feedback.
  @override
  Widget build(BuildContext context) => Padding(
    key: AttendanceTabKeys.bar,
    padding: const EdgeInsets.symmetric(horizontal: AppTheme.screenPadding, vertical: AppTheme.space8),
    child: Row(
      spacing: AppTheme.space8,
      children: [
        for (final tab in AttendanceTab.values)
          Expanded(
            child: tab == selected ? _SelectedPart(tab: tab) : _OtherPart(tab: tab),
          ),
      ],
    ),
  );
}

/// The chosen part. Not a button: there is nowhere to go.
class _SelectedPart extends StatelessWidget {
  const _SelectedPart({required this.tab});

  final AttendanceTab tab;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSecondaryContainer;
    return KeyedSubtree(
      key: AttendanceTabKeys.option(tab),
      child: Semantics(
        selected: true,
        child: Container(
          key: AttendanceTabKeys.selected,
          constraints: const BoxConstraints(minHeight: AppTheme.minTouchTarget),
          padding: const EdgeInsets.all(AppTheme.space8),
          decoration: BoxDecoration(
            color: theme.colorScheme.secondaryContainer,
            borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
          ),
          child: _PartContent(tab: tab, selected: true, color: color),
        ),
      ),
    );
  }
}

/// The other part, as a wide button.
class _OtherPart extends StatelessWidget {
  const _OtherPart({required this.tab});

  final AttendanceTab tab;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    // dart format off
    return IconButton( // ui-lint: ignore UI028 required by plan
      key: AttendanceTabKeys.option(tab),
      style: IconButton.styleFrom( // ui-lint: ignore UI028 required by plan
        minimumSize: const Size.fromHeight(AppTheme.minTouchTarget),
        padding: const EdgeInsets.all(AppTheme.space8),
        side: BorderSide(color: colors.outline),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppTheme.buttonRadius)),
      ),
      onPressed: () {
        unawaited(HapticFeedback.selectionClick());
        context.go(tab.location);
      },
      icon: _PartContent(tab: tab, selected: false, color: colors.onSurface),
    );
    // dart format on
  }
}

class _PartContent extends StatelessWidget {
  const _PartContent({required this.tab, required this.selected, required this.color});

  final AttendanceTab tab;
  final bool selected;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final (icon, selectedIcon) = switch (tab) {
      AttendanceTab.mark => (
        Icons.how_to_reg_outlined, // ui-lint: ignore UI029 icon pair set by the plan
        Icons.how_to_reg, // ui-lint: ignore UI029 icon pair set by the plan
      ),
      AttendanceTab.mine => (
        Icons.fact_check_outlined, // ui-lint: ignore UI029 icon pair set by the plan
        Icons.fact_check, // ui-lint: ignore UI029 icon pair set by the plan
      ),
    };
    // With large system text the label goes below the icon instead of breaking in the middle of the word.
    return Wrap(
      alignment: WrapAlignment.center,
      runAlignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppTheme.space8,
      children: [
        Icon(selected ? selectedIcon : icon, color: color),
        Text(
          tab.label,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: color),
        ),
      ],
    );
  }
}
