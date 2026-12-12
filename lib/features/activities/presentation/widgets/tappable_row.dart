import 'package:flutter/material.dart';
import 'package:tekton_core/tekton_core.dart' show AppSizes, AppSpacing, PressScale, ThemeContext;

/// A list row that opens something, with the same touch feedback as `AppListTile`.
///
/// For the rows `AppListTile` cannot draw: separate subtitle lines or a dimmed title.
class TappableRow extends StatelessWidget {
  const TappableRow({required this.onTap, required this.content, required this.trailing, super.key});

  final VoidCallback onTap;
  final Widget content;
  final Widget trailing;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = context.reduceMotion;
    return PressScale(
      // Half of the button scale: a whole row shrinking as much as a button reads as a jump.
      scale: 1 - (1 - context.motion.pressScale) / 2,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          splashFactory: context.isCupertino || reduceMotion ? NoSplash.splashFactory : null,
          highlightColor: reduceMotion ? Colors.transparent : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: AppSizes.listTile),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.s16, AppSpacing.s12, AppSpacing.s4, AppSpacing.s12),
              child: Row(
                children: [
                  Expanded(child: content),
                  const SizedBox(width: AppSpacing.s8),
                  trailing,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
