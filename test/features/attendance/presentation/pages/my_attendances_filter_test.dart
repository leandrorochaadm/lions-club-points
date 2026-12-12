import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekton_core/tekton_core.dart' show AppListTile;
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_filter.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/my_attendances_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';

import 'package:tekton_core/tekton_core.dart' show AppFilterChip;
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _filterEmptyMessage = 'Nenhuma presença nesta situação.';
const _noAttendancesMessage = 'Você ainda não tem presenças.';

// Tall enough to build every row without scrolling.
const _tallScreen = Size(360, 6000);

Attendance _attendance(int index, {AttendanceStatus status = AttendanceStatus.approved, String? name, DateTime? day}) =>
    Attendance(
      id: 'a$index',
      activityId: 'e$index',
      memberId: 'm1',
      day: day ?? DateTime(2026, 10, 20 - index),
      status: status,
      activityName: name ?? 'Evento $index',
    );

/// João with 2 pending and 2 approved attendances.
List<Attendance> _mixed() => [
  _attendance(1, status: AttendanceStatus.pending),
  _attendance(2),
  _attendance(3, status: AttendanceStatus.pending),
  _attendance(4),
];

ProviderContainer _container(FakeMemberAttendanceRepository repository) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [memberAttendanceRepositoryProvider.overrideWithValue(repository)],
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

Finder _chip(AttendanceFilter filter) => find.byKey(MyAttendancesKeys.filter(filter));

bool _isSelected(WidgetTester tester, AttendanceFilter filter) => tester.widget<AppFilterChip>(_chip(filter)).selected;

/// Scrolls the filter bar to the chip and taps it, without waiting for the answer.
Future<void> _tapChip(WidgetTester tester, AttendanceFilter filter) async {
  await tester.ensureVisible(_chip(filter));
  await tester.pump();
  await tester.tap(_chip(filter));
}

Future<void> _choose(WidgetTester tester, AttendanceFilter filter) async {
  await _tapChip(tester, filter);
  await tester.pumpAndSettle();
}

Future<void> _tapSeeMore(WidgetTester tester) async {
  await tester.tap(find.byKey(MyAttendancesKeys.seeMore));
  await tester.pumpAndSettle();
}

Finder _shownItems() => find.descendant(of: find.byKey(MyAttendancesKeys.list), matching: find.byType(AppListTile));

Finder _inItem(String attendanceId, String text) =>
    find.descendant(of: find.byKey(MyAttendancesKeys.item(attendanceId)), matching: find.text(text));

void main() {
  // REQ-028: João with 2 pending attendances chooses "Pendentes": 2 attendances
  testWidgets('should show the 2 pending attendances when choosing Pendentes', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _mixed();
    await _pumpPage(tester, repository);

    await _choose(tester, AttendanceFilter.pending);

    expect(_shownItems(), findsNWidgets(2));
    expect(_inItem('a1', 'pendente'), findsOneWidget);
    expect(_inItem('a3', 'pendente'), findsOneWidget);
    expect(_isSelected(tester, AttendanceFilter.pending), isTrue);
    expect(_isSelected(tester, AttendanceFilter.all), isFalse);
    expect(repository.listed.last, (limit: 21, offset: 0));
    expect(repository.listedStatuses, [null, AttendanceStatus.pending]);
  });

  // REQ-028: João chooses "Canceladas", with the meeting of 08/12 canceled: 1 attendance, the one of 08/12
  testWidgets('should show only the canceled meeting of August 12 when choosing Canceladas', (tester) async {
    final repository = FakeMemberAttendanceRepository()
      ..attendances = [
        _attendance(1, status: AttendanceStatus.canceled, name: 'Reunião de 12 de agosto', day: DateTime(2026, 8, 12)),
        _attendance(2, name: 'Reunião de 5 de agosto', day: DateTime(2026, 8, 5)),
      ];
    await _pumpPage(tester, repository);

    await _choose(tester, AttendanceFilter.canceled);

    expect(_shownItems(), findsOneWidget);
    expect(_inItem('a1', 'Reunião de 12 de agosto'), findsOneWidget);
    expect(_inItem('a1', 'cancelada'), findsOneWidget);
    expect(find.text('Reunião de 5 de agosto'), findsNothing);
    expect(repository.listedStatuses.last, AttendanceStatus.canceled);
  });

  // REQ-028: João without a rejected attendance chooses "Recusadas": 0 attendances,
  // "Nenhuma presença nesta situação."
  testWidgets('should show the filter empty notice when there is no rejected attendance', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _mixed();
    await _pumpPage(tester, repository);

    await _choose(tester, AttendanceFilter.rejected);

    expect(find.byKey(MyAttendancesKeys.emptyInFilter), findsOneWidget);
    expect(find.text(_filterEmptyMessage), findsOneWidget);
    expect(find.text(_noAttendancesMessage), findsNothing);
    expect(find.byType(AppListTile), findsNothing);
    expect(find.byKey(MyAttendancesKeys.seeMore), findsNothing);
    expect(find.byKey(MyAttendancesKeys.filterBar), findsOneWidget);
    expect(repository.listedStatuses.last, AttendanceStatus.rejected);
  });

  // REQ-028: the screen offers the filter Todas, Pendentes, Aprovadas, Recusadas and Canceladas
  testWidgets('should start with Todas selected and list every status', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _mixed();
    await _pumpPage(tester, repository);

    const labels = {
      AttendanceFilter.all: 'Todas',
      AttendanceFilter.pending: 'Pendentes',
      AttendanceFilter.approved: 'Aprovadas',
      AttendanceFilter.rejected: 'Recusadas',
      AttendanceFilter.canceled: 'Canceladas',
    };
    for (final MapEntry(key: filter, value: label) in labels.entries) {
      expect(find.descendant(of: _chip(filter), matching: find.text(label)), findsOneWidget);
      expect(_isSelected(tester, filter), filter == AttendanceFilter.all);
    }
    expect(_shownItems(), findsNWidgets(4));
    expect(repository.listedStatuses, [null]);
  });

  // REQ-028: going back to "Todas" after "Pendentes" shows every attendance again
  testWidgets('should list every attendance again when choosing Todas', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _mixed();
    await _pumpPage(tester, repository);
    await _choose(tester, AttendanceFilter.pending);

    await _choose(tester, AttendanceFilter.all);

    expect(_shownItems(), findsNWidgets(4));
    expect(repository.listed.last, (limit: 21, offset: 0));
    expect(repository.listedStatuses, [null, AttendanceStatus.pending, null]);
  });

  // REQ-028: a member without any attendance keeps the general notice on "Todas", not the filter one
  testWidgets('should keep the no attendances notice for Todas', (tester) async {
    await _pumpPage(tester, FakeMemberAttendanceRepository());

    expect(find.byKey(MyAttendancesKeys.filterBar), findsOneWidget);
    expect(find.byKey(MyAttendancesKeys.empty), findsOneWidget);
    expect(find.text(_noAttendancesMessage), findsOneWidget);
    expect(find.byKey(MyAttendancesKeys.emptyInFilter), findsNothing);
    expect(find.text(_filterEmptyMessage), findsNothing);
  });

  // REQ-028: with 25 approved attendances, "Ver mais" stays within the chosen filter: 20, then 25
  testWidgets('should load more within the chosen filter', (tester) async {
    final repository = FakeMemberAttendanceRepository()
      ..attendances = [
        _attendance(0, status: AttendanceStatus.pending),
        for (var i = 1; i <= 25; i++) _attendance(i),
      ];
    await _pumpPage(tester, repository);
    await _choose(tester, AttendanceFilter.approved);

    expect(_shownItems(), findsNWidgets(20));

    await _tapSeeMore(tester);

    expect(_shownItems(), findsNWidgets(25));
    expect(find.byKey(MyAttendancesKeys.item('a0')), findsNothing);
    expect(find.byKey(MyAttendancesKeys.seeMore), findsNothing);
    expect(repository.listed.last, (limit: 21, offset: 20));
    expect(repository.listedStatuses.last, AttendanceStatus.approved);
  });

  // REQ-028: changing the filter after "Ver mais" starts over from the first page of the new filter
  testWidgets('should start over from the first page when the filter changes', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = [for (var i = 0; i < 45; i++) _attendance(i)];
    await _pumpPage(tester, repository);
    await _tapSeeMore(tester);
    expect(_shownItems(), findsNWidgets(40));

    await _choose(tester, AttendanceFilter.approved);

    expect(_shownItems(), findsNWidgets(20));
    expect(find.byKey(MyAttendancesKeys.item('a0')), findsOneWidget);
    expect(find.byKey(MyAttendancesKeys.seeMore), findsOneWidget);
    expect(repository.listed.last, (limit: 21, offset: 0));
    expect(repository.listedStatuses.last, AttendanceStatus.approved);
  });

  // REQ-028: tapping the filter already chosen reads nothing again
  testWidgets('should not reload when tapping the selected filter', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _mixed();
    await _pumpPage(tester, repository);

    await _choose(tester, AttendanceFilter.all);

    expect(repository.listCalls, 1);
    expect(_isSelected(tester, AttendanceFilter.all), isTrue);
    expect(_shownItems(), findsNWidgets(4));
  });

  // REQ-028: a quick double tap on "Pendentes" reads the pending page once
  testWidgets('should read the pending page once when tapping Pendentes twice', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _mixed();
    await _pumpPage(tester, repository);
    final held = Completer<Result<List<Attendance>>>();
    repository.listHeld = held;

    await _tapChip(tester, AttendanceFilter.pending);
    await tester.tap(_chip(AttendanceFilter.pending));
    await tester.pump();
    await tester.tap(_chip(AttendanceFilter.pending));
    await tester.pump(const Duration(seconds: 1));

    expect(repository.listCalls, 2);

    held.complete(Result.success([_attendance(1, status: AttendanceStatus.pending)]));
    await tester.pumpAndSettle();

    expect(find.byKey(MyAttendancesKeys.list), findsOneWidget);
    expect(_shownItems(), findsOneWidget);
    expect(_isSelected(tester, AttendanceFilter.pending), isTrue);
  });

  // REQ-028: while the filter loads, the screen shows the loading view and keeps the filters
  testWidgets('should show the loading view and the filter bar while the filter loads', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _mixed();
    await _pumpPage(tester, repository);
    final held = Completer<Result<List<Attendance>>>();
    repository.listHeld = held;

    await _tapChip(tester, AttendanceFilter.pending);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);
    expect(find.byKey(MyAttendancesKeys.filterBar), findsOneWidget);
    expect(find.text(_filterEmptyMessage), findsNothing);

    held.complete(Result.success([_attendance(1, status: AttendanceStatus.pending)]));
    await tester.pumpAndSettle();

    expect(find.byKey(AsyncViewKeys.loading), findsNothing);
    expect(_shownItems(), findsOneWidget);
  });

  // REQ-028: without internet when changing the filter, the error shows, and trying again lists that filter
  testWidgets('should show the error and retry within the chosen filter', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _mixed();
    await _pumpPage(tester, repository);
    repository.listResult = const Result.failure(NetworkFailure());

    await _choose(tester, AttendanceFilter.pending);

    expect(find.byKey(AsyncViewKeys.error), findsOneWidget);
    expect(find.text('Não foi possível conectar. Verifique sua internet e tente de novo.'), findsOneWidget);
    expect(find.text('Tentar de novo'), findsOneWidget);
    expect(find.byKey(MyAttendancesKeys.filterBar), findsOneWidget);

    repository.listResult = null;
    await tester.tap(find.byKey(StateViewsKeys.retry));
    await tester.pumpAndSettle();

    expect(find.byKey(AsyncViewKeys.error), findsNothing);
    expect(_shownItems(), findsNWidgets(2));
    expect(repository.listedStatuses, [null, AttendanceStatus.pending, AttendanceStatus.pending]);
  });

  // REQ-028: with reduced motion, changing the filter shows the result without animations
  testWidgets('should switch filters without animations when motion is reduced', (tester) async {
    // Set on the platform, so the framework's own chip and ink animations are shortened too.
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await _pumpPage(tester, FakeMemberAttendanceRepository()..attendances = _mixed());

    await _tapChip(tester, AttendanceFilter.rejected);
    // The first frame applies the filter and the second delivers its data: no time passes.
    await tester.pump();
    await tester.pump();

    expect(find.byKey(MyAttendancesKeys.emptyInFilter), findsOneWidget);
    expect(find.byKey(MyAttendancesKeys.list), findsNothing);

    // Long enough only for the shortened chip and ink feedback.
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump();

    expect(tester.hasRunningAnimations, isFalse);
  });
}
