import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_tab.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/member_activities_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';

import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/pump_app.dart';

Future<void> _pumpPage(WidgetTester tester, FakeMemberActivityRepository repository) async {
  await pumpApp(
    tester,
    const MemberActivitiesPage(),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [memberActivityRepositoryProvider.overrideWithValue(repository)],
    ),
  );
  await tester.pumpAndSettle();
}

void _expectBarAbove(WidgetTester tester, Key content) {
  expect(find.byKey(AttendanceTabKeys.bar), findsOneWidget);
  expect(
    tester.getBottomLeft(find.byKey(AttendanceTabKeys.bar)).dy,
    lessThanOrEqualTo(tester.getTopLeft(find.byKey(content)).dy),
  );
}

void main() {
  // REQ-088: the activities are the Marcar part: bar on top with Marcar chosen, no icon on the app bar
  testWidgets('should show the tab bar on top with Marcar selected and no app bar icon', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository());

    expect(
      find.descendant(
        of: find.byKey(AttendanceTabKeys.option(AttendanceTab.mark)),
        matching: find.byKey(AttendanceTabKeys.selected),
      ),
      findsOneWidget,
    );
    expect(find.descendant(of: find.byType(AppBar), matching: find.byType(IconButton)), findsNothing);
    expect(
      find.descendant(of: find.byKey(AttendanceTabKeys.bar), matching: find.byKey(MemberActivitiesKeys.myAttendances)),
      findsOneWidget,
    );
    expect(tester.widget(find.byType(IconButton)).key, MemberActivitiesKeys.myAttendances);
  });

  // REQ-088: with no activity the bar stays above the empty message
  testWidgets('should keep the tab bar above the empty message', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository());

    expect(find.text('Nenhum evento aberto para marcar presença agora.'), findsOneWidget);
    _expectBarAbove(tester, MemberActivitiesKeys.empty);
  });

  // REQ-088: on a failure the bar stays above the retry
  testWidgets('should keep the tab bar above the error with retry', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository()..result = const Result.failure(NetworkFailure()));

    expect(find.byKey(StateViewsKeys.retry), findsOneWidget);
    _expectBarAbove(tester, AsyncViewKeys.error);
  });
}
