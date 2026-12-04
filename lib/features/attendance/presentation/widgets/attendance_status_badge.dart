import 'package:flutter/material.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_status_label.dart';
import 'package:tekton_core/tekton_core.dart' show ThemeContext;

/// Label of an attendance status on a background of the matching theme color.
class AttendanceStatusBadge extends StatelessWidget {
  const AttendanceStatusBadge({super.key, required this.status});

  final AttendanceStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // REQ-026
    final (background, foreground) = switch (status) {
      AttendanceStatus.pending => (colors.secondaryContainer, colors.onSecondaryContainer),
      AttendanceStatus.approved => (colors.primaryContainer, colors.onPrimaryContainer),
      AttendanceStatus.rejected => (colors.errorContainer, colors.onErrorContainer),
      AttendanceStatus.canceled => (colors.surfaceContainerHighest, colors.onSurfaceVariant),
    };
    return DecoratedBox(
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(AppTheme.buttonRadius)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppTheme.space8, vertical: AppTheme.space4),
        child: Text(status.label, style: context.text.labelLarge?.copyWith(color: foreground)),
      ),
    );
  }
}
