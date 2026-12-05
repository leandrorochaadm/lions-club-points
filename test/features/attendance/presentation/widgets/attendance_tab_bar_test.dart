import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/attendance_tab_bar.dart';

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

Finder _inOption(AttendanceTab tab, Finder matching) =>
    find.descendant(of: find.byKey(AttendanceTabKeys.option(tab)), matching: matching);

void main() {
  group('AttendanceTabBar', () {
    // REQ-088: the chosen part is marked with color and filled icon, the other one is a button
    testWidgets('should mark the selected part and offer the other as a button', (tester) async {
      await _pumpBar(tester, AttendanceTab.mark);

      expect(find.byKey(AttendanceTabKeys.bar), findsOneWidget);
      expect(find.byKey(AttendanceTabKeys.selected), findsOneWidget);
      expect(_inOption(AttendanceTab.mark, find.byKey(AttendanceTabKeys.selected)), findsOneWidget);
      expect(_inOption(AttendanceTab.mark, find.text('Marcar')), findsOneWidget);
      expect(_inOption(AttendanceTab.mark, find.byIcon(Icons.how_to_reg)), findsOneWidget);
      expect(_inOption(AttendanceTab.mark, find.byType(IconButton)), findsNothing);

      expect(find.byType(IconButton), findsOneWidget);
      expect(tester.widget(find.byType(IconButton)).key, AttendanceTabKeys.option(AttendanceTab.mine));
      expect(_inOption(AttendanceTab.mine, find.text('Minhas')), findsOneWidget);
      expect(_inOption(AttendanceTab.mine, find.byIcon(Icons.fact_check_outlined)), findsOneWidget);

      final selected = tester.widget<Container>(find.byKey(AttendanceTabKeys.selected));
      final colors = Theme.of(tester.element(find.byKey(AttendanceTabKeys.selected))).colorScheme;
      final decoration = selected.decoration;
      expect(decoration is BoxDecoration ? decoration.color : selected.color, colors.secondaryContainer);

      final mark = tester.getRect(find.byKey(AttendanceTabKeys.selected));
      final mine = tester.getRect(find.byKey(AttendanceTabKeys.option(AttendanceTab.mine)));
      expect(mark.right, lessThanOrEqualTo(mine.left));
      expect(mark.height, greaterThanOrEqualTo(kMinInteractiveDimension));
      expect(mine.height, greaterThanOrEqualTo(kMinInteractiveDimension));
      expect(mine.width, greaterThan(140));
    });

    // REQ-088: tapping Minhas goes to my attendances
    testWidgets('should go to my attendances when tapping Minhas', (tester) async {
      await _pumpBar(tester, AttendanceTab.mark);

      await tester.tap(find.byKey(AttendanceTabKeys.option(AttendanceTab.mine)));
      await tester.pumpAndSettle();

      expect(find.text('destino: /associado/presencas'), findsOneWidget);
    });

    // REQ-088: with Minhas chosen, tapping Marcar goes to the activities
    testWidgets('should go to the activities when tapping Marcar', (tester) async {
      await _pumpBar(tester, AttendanceTab.mine);

      expect(_inOption(AttendanceTab.mine, find.byKey(AttendanceTabKeys.selected)), findsOneWidget);
      expect(_inOption(AttendanceTab.mine, find.byIcon(Icons.fact_check)), findsOneWidget);
      expect(_inOption(AttendanceTab.mark, find.byIcon(Icons.how_to_reg_outlined)), findsOneWidget);
      expect(tester.widget(find.byType(IconButton)).key, AttendanceTabKeys.option(AttendanceTab.mark));

      await tester.tap(find.byKey(AttendanceTabKeys.option(AttendanceTab.mark)));
      await tester.pumpAndSettle();

      expect(find.text('destino: /associado/eventos'), findsOneWidget);
    });

    // REQ-088: the chosen part is not a button, so tapping it again does nothing
    testWidgets('should not navigate when tapping the selected part', (tester) async {
      await _pumpBar(tester, AttendanceTab.mark);

      await tester.tap(find.byKey(AttendanceTabKeys.selected));
      await tester.tap(find.byKey(AttendanceTabKeys.selected));
      await tester.pumpAndSettle();

      expect(find.byType(AttendanceTabBar), findsOneWidget);
      expect(find.textContaining('destino:'), findsNothing);
    });
  });
}
