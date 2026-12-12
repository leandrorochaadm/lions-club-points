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
import 'package:lions_club_points/features/attendance/presentation/pages/my_attendances_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';

import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _emptyMessage = 'Você ainda não tem presenças.';
const _seeMore = 'Ver mais';
const _loadingMore = 'Carregando...';

// Tall enough to build the 45 rows without scrolling.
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

List<Attendance> _attendances(int count) => [for (var i = 0; i < count; i++) _attendance(i)];

ProviderContainer _container(FakeMemberAttendanceRepository repository, {FakeMemberActivityRepository? activities}) =>
    ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        memberAttendanceRepositoryProvider.overrideWithValue(repository),
        memberActivityRepositoryProvider.overrideWithValue(activities ?? FakeMemberActivityRepository()),
      ],
    );

Future<void> _pumpPage(
  WidgetTester tester,
  FakeMemberAttendanceRepository repository, {
  FakeMemberActivityRepository? activities,
}) async {
  await pumpApp(
    tester,
    const MyAttendancesPage(),
    container: _container(repository, activities: activities),
    size: _tallScreen,
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
}

Finder _shownItems() => find.descendant(of: find.byKey(MyAttendancesKeys.list), matching: find.byType(AppListTile));

Finder _inItem(String attendanceId, String text) =>
    find.descendant(of: find.byKey(MyAttendancesKeys.item(attendanceId)), matching: find.text(text));

Future<void> _tapSeeMore(WidgetTester tester) async {
  await tester.tap(find.byKey(MyAttendancesKeys.seeMore));
  await tester.pumpAndSettle();
}

void main() {
  // REQ-027: João with 45 attendances opens the screen and taps "Ver mais" twice: 20, then 40, then 45 shown,
  // without "Ver mais" at the end
  testWidgets('should show 20, 40 and 45 attendances when tapping see more twice', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _attendances(45);
    await _pumpPage(tester, repository);

    expect(_shownItems(), findsNWidgets(20));
    expect(find.text(_seeMore), findsOneWidget);

    await _tapSeeMore(tester);

    expect(_shownItems(), findsNWidgets(40));
    expect(find.text(_seeMore), findsOneWidget);

    await _tapSeeMore(tester);

    expect(_shownItems(), findsNWidgets(45));
    expect(find.byKey(MyAttendancesKeys.seeMore), findsNothing);
    expect(find.text(_seeMore), findsNothing);
    expect(repository.listed, [(limit: 21, offset: 0), (limit: 21, offset: 20), (limit: 21, offset: 40)]);

    // Newest first: the appended pages go after the ones already shown.
    final tops = [
      for (final id in ['a0', 'a19', 'a20', 'a39', 'a40', 'a44'])
        tester.getTopLeft(find.byKey(MyAttendancesKeys.item(id))).dy,
    ];
    for (var i = 1; i < tops.length; i++) {
      expect(tops[i - 1], lessThan(tops[i]));
    }
  });

  // REQ-027: João with 20 attendances: 20 shown, 0 "Ver mais" buttons
  testWidgets('should not offer see more when there are exactly 20', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _attendances(20);
    await _pumpPage(tester, repository);

    expect(_shownItems(), findsNWidgets(20));
    expect(find.byKey(MyAttendancesKeys.seeMore), findsNothing);
    expect(find.text(_seeMore), findsNothing);
    expect(repository.listCalls, 1);
  });

  // REQ-027: João with 21 attendances: 20 shown, 1 "Ver mais" button
  testWidgets('should offer see more when there are 21', (tester) async {
    await _pumpPage(tester, FakeMemberAttendanceRepository()..attendances = _attendances(21));

    expect(_shownItems(), findsNWidgets(20));
    expect(find.byKey(MyAttendancesKeys.seeMore), findsOneWidget);
    expect(find.text(_seeMore), findsOneWidget);
  });

  // REQ-027: the board launched João's attendance on 20/10: 1 "aprovada" attendance in his list
  testWidgets('should show an attendance launched by the board as approved', (tester) async {
    final repository = FakeMemberAttendanceRepository()
      ..attendances = [_attendance(1, name: 'Campanha do agasalho', day: DateTime(2026, 10, 20))];
    await _pumpPage(tester, repository);

    expect(_shownItems(), findsOneWidget);
    expect(_inItem('a1', 'Campanha do agasalho'), findsOneWidget);
    expect(_inItem('a1', 'aprovada'), findsOneWidget);
  });

  // REQ-027: on 20/10, the meeting of 05/08 is out of the activity list: "Reunião de 5 de agosto — aprovada" in my
  // attendances, 1 item
  testWidgets('should show the meeting of August 5 approved even outside the activity list', (tester) async {
    final repository = FakeMemberAttendanceRepository()
      ..attendances = [_attendance(1, name: 'Reunião de 5 de agosto', day: DateTime(2026, 8, 5))];
    final activities = FakeMemberActivityRepository();
    await _pumpPage(tester, repository, activities: activities);

    expect(_shownItems(), findsOneWidget);
    expect(_inItem('a1', 'Reunião de 5 de agosto'), findsOneWidget);
    expect(_inItem('a1', 'aprovada'), findsOneWidget);
    expect(activities.calls, 0);
  });

  // REQ-027: a new member without attendances: 0 items, "Você ainda não tem presenças."
  testWidgets('should show the empty notice when the member has no attendance', (tester) async {
    await _pumpPage(tester, FakeMemberAttendanceRepository());

    expect(find.byKey(MyAttendancesKeys.empty), findsOneWidget);
    expect(find.text(_emptyMessage), findsOneWidget);
    expect(find.byType(AppListTile), findsNothing);
    expect(find.byKey(MyAttendancesKeys.seeMore), findsNothing);
  });

  // REQ-027: pending, rejected and canceled attendances show their status in the list
  testWidgets('should show the status of every attendance', (tester) async {
    final repository = FakeMemberAttendanceRepository()
      ..attendances = [
        _attendance(1, status: AttendanceStatus.pending),
        _attendance(2, status: AttendanceStatus.rejected),
        _attendance(3, status: AttendanceStatus.canceled),
      ];
    await _pumpPage(tester, repository);

    expect(_shownItems(), findsNWidgets(3));
    expect(_inItem('a1', 'pendente'), findsOneWidget);
    expect(_inItem('a2', 'recusada'), findsOneWidget);
    expect(_inItem('a3', 'cancelada'), findsOneWidget);
  });

  // REQ-027: tapping "Ver mais" twice while the second page loads asks for it only once
  testWidgets('should load the next page only once when tapping see more twice', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _attendances(45);
    await _pumpPage(tester, repository);
    final held = Completer<Result<List<Attendance>>>();
    repository.listHeld = held;

    await tester.tap(find.byKey(MyAttendancesKeys.seeMore));
    await tester.pump();
    await tester.tap(find.byKey(MyAttendancesKeys.seeMore));
    await tester.pump(const Duration(seconds: 1));

    expect(repository.listCalls, 2);
    expect(find.text(_loadingMore), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(
            find.descendant(of: find.byKey(MyAttendancesKeys.seeMore), matching: find.byType(TextButton)),
          )
          .onPressed,
      isNull,
    );
    expect(_shownItems(), findsNWidgets(20));

    held.complete(Result.success(repository.attendances.sublist(20, 41)));
    await tester.pumpAndSettle();

    expect(_shownItems(), findsNWidgets(40));
    expect(find.text(_loadingMore), findsNothing);
    expect(
      tester
          .widget<TextButton>(
            find.descendant(of: find.byKey(MyAttendancesKeys.seeMore), matching: find.byType(TextButton)),
          )
          .onPressed,
      isNotNull,
    );
  });

  // REQ-027: without internet when tapping "Ver mais", the 20 attendances and the button stay, with the failure notice
  testWidgets('should keep the list and show the failure when loading more fails', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _attendances(45);
    await _pumpPage(tester, repository);
    repository.listResult = const Result.failure(NetworkFailure());

    await _tapSeeMore(tester);

    expect(find.text('Não foi possível conectar. Verifique sua internet e tente de novo.'), findsOneWidget);
    expect(_shownItems(), findsNWidgets(20));
    expect(
      tester
          .widget<TextButton>(
            find.descendant(of: find.byKey(MyAttendancesKeys.seeMore), matching: find.byType(TextButton)),
          )
          .onPressed,
      isNotNull,
    );

    repository.listResult = null;
    await _tapSeeMore(tester);

    expect(_shownItems(), findsNWidgets(40));
    expect(repository.listed.last, (limit: 21, offset: 20));
  });

  // REQ-027: a failure on the first page shows the error, and trying again shows the list
  testWidgets('should show the error and retry when the first page fails', (tester) async {
    final repository = FakeMemberAttendanceRepository()
      ..attendances = _attendances(20)
      ..listResult = const Result.failure(UnexpectedFailure());
    await _pumpPage(tester, repository);

    expect(find.byKey(AsyncViewKeys.error), findsOneWidget);
    expect(find.text(const UnexpectedFailure().message), findsOneWidget);
    expect(find.byKey(StateViewsKeys.retry), findsOneWidget);

    repository.listResult = null;
    await tester.tap(find.byKey(StateViewsKeys.retry));
    await tester.pumpAndSettle();

    expect(repository.listCalls, 2);
    expect(find.byKey(AsyncViewKeys.error), findsNothing);
    expect(_shownItems(), findsNWidgets(20));
  });

  // REQ-027: while the first page loads, the screen shows the loading view
  testWidgets('should show the loading view while the first page loads', (tester) async {
    final held = Completer<Result<List<Attendance>>>();
    final repository = FakeMemberAttendanceRepository()..listHeld = held;
    await pumpApp(
      tester,
      const MyAttendancesPage(),
      container: _container(repository),
      size: _tallScreen,
      reduceMotion: true,
    );
    await tester.pump();

    expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);
    expect(find.text(_emptyMessage), findsNothing);

    held.complete(Result.success(_attendances(1)));
    await tester.pumpAndSettle();

    expect(find.byKey(AsyncViewKeys.loading), findsNothing);
    expect(_shownItems(), findsOneWidget);
  });

  // REQ-027: with reduced motion the list of 20 attendances shows without animations
  testWidgets('should show the list with reduced motion', (tester) async {
    await pumpApp(
      tester,
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: const MyAttendancesPage(),
        ),
      ),
      container: _container(FakeMemberAttendanceRepository()..attendances = _attendances(20)),
      size: _tallScreen,
      reduceMotion: true,
    );
    // One frame delivers the data: nothing may still be moving after it.
    await tester.pump();

    expect(find.byKey(MyAttendancesKeys.list), findsOneWidget);
    expect(_shownItems(), findsNWidgets(20));
    expect(tester.hasRunningAnimations, isFalse);
  });
}
