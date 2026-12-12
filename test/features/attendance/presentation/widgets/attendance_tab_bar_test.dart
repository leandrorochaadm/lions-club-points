import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/attendance_tab_bar.dart';

import 'package:tekton_core/tekton_core.dart' show AppIcons, AppSegmentedControl;

import '../../../../helpers/attendance_tab_finders.dart';
import '../../../../helpers/pump_app.dart';

Future<void> _pumpBar(WidgetTester tester, AttendanceTab selected) async {
  await pumpAppWithRouter(
    tester,
    Scaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [AttendanceTabBar(selected: selected)],
      ),
    ),
    container: ProviderContainer(),
    destinations: [Routes.memberActivities, Routes.myAttendances],
  );
  await tester.pumpAndSettle();
}

IconData? _iconOf(WidgetTester tester, AttendanceTab tab) {
  final control = tester.widget<AppSegmentedControl<AttendanceTab>>(find.byType(AppSegmentedControl<AttendanceTab>));
  return control.iconOf?.call(tab);
}

void main() {
  group('AttendanceTabBar', () {
    // REQ-088: the chosen part is marked with color and filled icon, the other one is a button
    testWidgets('should mark the selected part and offer the other as a button', (tester) async {
      await _pumpBar(tester, AttendanceTab.mark);

      expect(find.byKey(AttendanceTabKeys.bar), findsOneWidget);
      expect(selectedAttendanceTab(tester), AttendanceTab.mark);
      expect(attendanceTabOption(AttendanceTab.mark), findsOneWidget);
      expect(attendanceTabOption(AttendanceTab.mine), findsOneWidget);
      expect(_iconOf(tester, AttendanceTab.mark), AppIcons.userCheck.fill);
      expect(_iconOf(tester, AttendanceTab.mine), AppIcons.checklist.regular);
      expect(find.byType(IconButton), findsNothing);
      expect(
        tester.getSize(find.byType(AppSegmentedControl<AttendanceTab>)).height,
        greaterThanOrEqualTo(kMinInteractiveDimension),
      );
    });

    // REQ-088: tapping Minhas goes to my attendances
    testWidgets('should go to my attendances when tapping Minhas', (tester) async {
      await _pumpBar(tester, AttendanceTab.mark);

      await tester.tap(attendanceTabOption(AttendanceTab.mine));
      await tester.pumpAndSettle();

      expect(find.text('destino: /associado/presencas'), findsOneWidget);
    });

    // REQ-088: with Minhas chosen, tapping Marcar goes to the activities
    testWidgets('should go to the activities when tapping Marcar', (tester) async {
      await _pumpBar(tester, AttendanceTab.mine);

      expect(selectedAttendanceTab(tester), AttendanceTab.mine);
      expect(_iconOf(tester, AttendanceTab.mine), AppIcons.checklist.fill);
      expect(_iconOf(tester, AttendanceTab.mark), AppIcons.userCheck.regular);

      await tester.tap(attendanceTabOption(AttendanceTab.mark));
      await tester.pumpAndSettle();

      expect(find.text('destino: /associado/eventos'), findsOneWidget);
    });

    // REQ-088: tapping the chosen part again does nothing
    testWidgets('should not navigate when tapping the selected part', (tester) async {
      await _pumpBar(tester, AttendanceTab.mark);

      await tester.tap(attendanceTabOption(AttendanceTab.mark));
      await tester.tap(attendanceTabOption(AttendanceTab.mark));
      await tester.pumpAndSettle();

      expect(find.byType(AttendanceTabBar), findsOneWidget);
      expect(find.textContaining('destino:'), findsNothing);
    });
  });
}
