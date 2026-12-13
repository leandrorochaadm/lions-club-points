import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_status_label.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/attendance_status_badge.dart';

import 'package:tekton_core/tekton_core.dart';

import '../../../../helpers/approval_celebration_helpers.dart';
import '../../../../helpers/pump_app.dart';

AppTone _toneOf(AttendanceStatus status) => switch (status) {
  AttendanceStatus.pending => AppTone.warning,
  AttendanceStatus.approved => AppTone.success,
  AttendanceStatus.rejected => AppTone.danger,
  AttendanceStatus.canceled => AppTone.neutral,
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
        // The pending dot pulses forever.
        reduceMotion: true,
      );
      await tester.pumpAndSettle();

      final badge = find.byType(AttendanceStatusBadge);
      final tone = tester.element(badge).tone(_toneOf(status));
      final text = tester.widget<Text>(find.descendant(of: badge, matching: find.byType(Text)));
      final box = tester.widget<DecoratedBox>(find.descendant(of: badge, matching: find.byType(DecoratedBox)).first);

      expect(text.data, status.label);
      expect(text.style?.color, tone.onContainer);
      expect((box.decoration as BoxDecoration).color, tone.container);
    });
  }

  // REQ-026: a new status takes the place of the old one in the same pill, with no vibration
  testWidgets('should switch and pop without vibrating when the status changes from pending to approved', (
    tester,
  ) async {
    final vibrations = recordVibrations(tester);
    final status = ValueNotifier(AttendanceStatus.pending);
    addTearDown(status.dispose);
    await pumpApp(
      tester,
      Scaffold(
        body: Center(
          child: ValueListenableBuilder<AttendanceStatus>(
            valueListenable: status,
            builder: (_, value, _) => AttendanceStatusBadge(status: value),
          ),
        ),
      ),
      container: ProviderContainer(),
    );
    // The pending dot pulses forever, so the test never settles.
    await tester.pump(const Duration(seconds: 1));

    status.value = AttendanceStatus.approved;
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text(AttendanceStatus.approved.label), findsOneWidget);
    expect(find.text(AttendanceStatus.pending.label), findsNothing);
    expect(
      find.descendant(of: find.byType(AttendanceStatusBadge), matching: find.byType(AppStatusPill)),
      findsOneWidget,
    );
    expect(vibrations(), 0);
  });

  // REQ-026: only a pending attendance pulses, with the dot in place of an icon
  testWidgets('should pulse only while pending', (tester) async {
    for (final status in AttendanceStatus.values) {
      await pumpApp(
        tester,
        Scaffold(
          body: Center(child: AttendanceStatusBadge(status: status)),
        ),
        container: ProviderContainer(),
        reduceMotion: true,
      );
      await tester.pumpAndSettle();

      final pill = tester.widget<AppStatusPill>(
        find.descendant(of: find.byType(AttendanceStatusBadge), matching: find.byType(AppStatusPill)),
      );

      expect(pill.live, status == AttendanceStatus.pending, reason: status.name);
      expect(pill.icon == null, status == AttendanceStatus.pending, reason: status.name);
    }
  });
}
