import 'package:flutter/material.dart';
import 'package:tekton_core/tekton_core.dart' show AppIcon, AppIconRole, AppSpacing;

/// The content of a popup menu item: icon and full text.
class MenuEntry extends StatelessWidget {
  const MenuEntry({required this.icon, required this.label, super.key});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      AppIcon(icon, role: AppIconRole.primary),
      const SizedBox(width: AppSpacing.s12),
      Flexible(child: Text(label)),
    ],
  );
}
