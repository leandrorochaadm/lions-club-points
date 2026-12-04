import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_status_label.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/attendance_status_badge.dart';

import '../../../../helpers/pump_app.dart';

(Color, Color) _colorsOf(AttendanceStatus status, ColorScheme scheme) => switch (status) {
  AttendanceStatus.pending => (scheme.secondaryContainer, scheme.onSecondaryContainer),
  AttendanceStatus.approved => (scheme.primaryContainer, scheme.onPrimaryContainer),
  AttendanceStatus.rejected => (scheme.errorContainer, scheme.onErrorContainer),
  AttendanceStatus.canceled => (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
};

void main() {
  // REQ-026: each attendance status shows its label with its own theme colors
  for (final status in AttendanceStatus.values) {
    testWidgets('should use the theme colors of each status (${status.name})', (tester) async {
      await pumpApp(
        tester,
        Scaffold(
          body: Center(child: AttendanceStatusBadge(status: status)),
        ),
        container: ProviderContainer(),
      );

      final badge = find.byType(AttendanceStatusBadge);
      final scheme = Theme.of(tester.element(badge)).colorScheme;
      final (background, foreground) = _colorsOf(status, scheme);
      final text = tester.widget<Text>(find.descendant(of: badge, matching: find.byType(Text)));
      final box = tester.widget<DecoratedBox>(find.descendant(of: badge, matching: find.byType(DecoratedBox)));

      expect(text.data, status.label);
      expect(text.style?.color, foreground);
      expect((box.decoration as BoxDecoration).color, background);
    });
  }
}
