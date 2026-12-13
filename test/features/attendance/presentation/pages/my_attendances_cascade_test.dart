import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/my_attendances_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppListView, StaggeredEntrance;

import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

// Tall enough to build the 45 rows without scrolling.
const _tallScreen = Size(360, 6000);

Attendance _attendance(int index) => Attendance(
  id: 'a$index',
  activityId: 'e$index',
  memberId: 'm1',
  day: DateTime(2026, 10, 20 - index),
  status: AttendanceStatus.approved,
  activityName: 'Evento $index',
);

List<Attendance> _attendances(int count) => [for (var i = 0; i < count; i++) _attendance(i)];

ProviderContainer _container(FakeMemberAttendanceRepository repository) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    memberAttendanceRepositoryProvider.overrideWithValue(repository),
    memberActivityRepositoryProvider.overrideWithValue(FakeMemberActivityRepository()),
  ],
);

Future<void> _pumpPage(WidgetTester tester, FakeMemberAttendanceRepository repository) async {
  await pumpApp(
    tester,
    const MyAttendancesPage(),
    container: _container(repository),
    size: _tallScreen,
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
}

int? _appendedFrom(WidgetTester tester) => tester.widget<AppListView>(find.byKey(MyAttendancesKeys.list)).appendedFrom;

void main() {
  // REQ-027
  testWidgets('should build the list with AppListView and stagger each attendance', (tester) async {
    await _pumpPage(tester, FakeMemberAttendanceRepository()..attendances = _attendances(45));

    expect(tester.widget(find.byKey(MyAttendancesKeys.list)), isA<AppListView>());
    for (var i = 0; i < 20; i++) {
      expect(
        find.ancestor(of: find.byKey(MyAttendancesKeys.item('a$i')), matching: find.byType(StaggeredEntrance)),
        findsOneWidget,
      );
    }
  });

  // REQ-027
  testWidgets('should pass the appended page start only on the frame that appends it', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _attendances(45);
    await _pumpPage(tester, repository);
    expect(_appendedFrom(tester), isNull);

    await tester.tap(find.byKey(MyAttendancesKeys.seeMore));
    await tester.pump();

    expect(_appendedFrom(tester), 20);
    await tester.pumpAndSettle();

    final held = Completer<Result<List<Attendance>>>();
    repository.listHeld = held;
    await tester.tap(find.byKey(MyAttendancesKeys.seeMore));
    await tester.pump();

    expect(_appendedFrom(tester), isNull);

    held.complete(Result.success(repository.attendances.sublist(40)));
    await tester.pumpAndSettle();
  });

  // REQ-027
  testWidgets('should keep the see more button alive after a page is appended', (tester) async {
    await _pumpPage(tester, FakeMemberAttendanceRepository()..attendances = _attendances(45));
    final before = tester.element(find.byKey(MyAttendancesKeys.seeMore));

    await tester.tap(find.byKey(MyAttendancesKeys.seeMore));
    await tester.pumpAndSettle();

    expect(tester.element(find.byKey(MyAttendancesKeys.seeMore)), same(before));
    expect(
      tester
          .widget<TextButton>(
            find.descendant(of: find.byKey(MyAttendancesKeys.seeMore), matching: find.byType(TextButton)),
          )
          .onPressed,
      isNotNull,
    );
  });
}
