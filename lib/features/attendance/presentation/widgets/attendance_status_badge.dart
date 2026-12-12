import 'package:flutter/material.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_status_label.dart';
import 'package:tekton_core/tekton_core.dart'
    show AppIcons, AppRadius, AppSpacing, AppStatusDot, AppTone, AppToneContext, ThemeContext, ValueSwitcher;

/// Icon and label of an attendance status on a background of the matching tone. A pending one pulses: it is still
/// waiting for an answer.
class AttendanceStatusBadge extends StatelessWidget {
  const AttendanceStatusBadge({super.key, required this.status});

  final AttendanceStatus status;

  @override
  Widget build(BuildContext context) {
    // REQ-026
    final (tone, icon) = switch (status) {
      AttendanceStatus.pending => (AppTone.warning, null),
      AttendanceStatus.approved => (AppTone.success, AppIcons.check.regular),
      AttendanceStatus.rejected => (AppTone.danger, AppIcons.close.regular),
      AttendanceStatus.canceled => (AppTone.neutral, AppIcons.cancelled.regular),
    };
    final colors = context.tone(tone);
    final style = context.text.labelLarge?.copyWith(color: colors.onContainer);
    return ValueSwitcher(
      valueKey: status,
      child: DecoratedBox(
        decoration: BoxDecoration(color: colors.container, borderRadius: BorderRadius.circular(AppRadius.small)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s8, vertical: AppSpacing.s4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon == null)
                AppStatusDot(tone: tone, live: true)
              else
                Icon(icon, size: style?.fontSize, color: colors.onContainer),
              const SizedBox(width: AppSpacing.s4),
              Flexible(child: Text(status.label, style: style)),
            ],
          ),
        ),
      ),
    );
  }
}
