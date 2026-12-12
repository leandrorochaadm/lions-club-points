import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekton_core/tekton_core.dart' show AppListTile;
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_undo_error.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_filter.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/my_attendances_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import '../../../../helpers/feedback_finders.dart';
import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _undoLabel = 'Desfazer';
const _undoingLabel = 'Desfazendo...';
const _seeMore = 'Ver mais';
const _notPendingMessage = 'Esta presença não pode mais ser desfeita. A lista foi atualizada.';

// Tall enough to build every row without scrolling.
const _tallScreen = Size(360, 6000);

Attendance _attendance(String id, String name, DateTime day, {AttendanceStatus status = AttendanceStatus.pending}) =>
    Attendance(id: id, activityId: 'e-$id', memberId: 'm1', day: day, status: status, activityName: name);

Attendance _august12({AttendanceStatus status = AttendanceStatus.pending}) =>
    _attendance('a1', 'Reunião de 12 de agosto', DateTime(2026, 8, 12), status: status);

/// João with the meetings of 12/08 and 19/08 pending and the one of 05/08 approved.
List<Attendance> _scenario() => [
  _attendance('a2', 'Reunião de 19 de agosto', DateTime(2026, 8, 19)),
  _august12(),
  _attendance('a3', 'Reunião de 5 de agosto', DateTime(2026, 8, 5), status: AttendanceStatus.approved),
];

ProviderContainer _container(FakeMemberAttendanceRepository attendances, FakeMemberActivityRepository activities) =>
    ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        memberAttendanceRepositoryProvider.overrideWithValue(attendances),
        memberActivityRepositoryProvider.overrideWithValue(activities),
        memberAccessRepositoryProvider.overrideWithValue(FakeMemberAccessRepository()),
      ],
    );

/// Opens the page. When [activities] is given, the activity list is kept alive, so a reload of it can be counted.
Future<void> _pumpPage(
  WidgetTester tester,
  FakeMemberAttendanceRepository repository, {
  FakeMemberActivityRepository? activities,
  bool reduceMotion = false,
}) async {
  final container = _container(repository, activities ?? FakeMemberActivityRepository());
  if (activities != null) container.listen(memberActivitiesProvider, (_, _) {});
  await pumpApp(
    tester,
    reduceMotion
        ? Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: const MyAttendancesPage(),
            ),
          )
        : const MyAttendancesPage(),
    container: container,
    size: _tallScreen,
    // The dot of a pending attendance pulses forever.
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
}

Future<void> _choosePending(WidgetTester tester) async {
  final chip = find.byKey(MyAttendancesKeys.filter(AttendanceFilter.pending));
  await tester.ensureVisible(chip);
  await tester.pump();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

Finder _undoButton(String attendanceId) => find.byKey(MyAttendancesKeys.undoButton(attendanceId));

Finder _item(String attendanceId) => find.byKey(MyAttendancesKeys.item(attendanceId));

Finder _shownItems() => find.descendant(of: find.byKey(MyAttendancesKeys.list), matching: find.byType(AppListTile));

bool _isEnabled(WidgetTester tester, Finder button) =>
    tester.widget<TextButton>(find.descendant(of: button, matching: find.byType(TextButton))).enabled;

Future<void> _tapUndo(WidgetTester tester, String attendanceId) async {
  await tester.tap(_undoButton(attendanceId));
  await tester.pumpAndSettle();
}

void _expectOnlyAugust19Pending(FakeMemberAttendanceRepository repository) {
  expect(repository.undoCalls, 1);
  expect(repository.undone, ['a1']);
  expect(repository.listed.last.offset, 0);
  expect(repository.listedStatuses.last, AttendanceStatus.pending);
  expect(_shownItems(), findsOneWidget);
  expect(_item('a2'), findsOneWidget);
  expect(_item('a1'), findsNothing);
  expect(find.text('Reunião de 12 de agosto'), findsNothing);
  expect(find.text('12/08'), findsNothing);
}

void main() {
  // REQ-030: João filters "Pendentes" and undoes the one of 12/08: 1 pending less, 0 attendances on 12/08
  testWidgets('should remove the pending attendance of August 12 when undoing in Pendentes', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _scenario();
    await _pumpPage(tester, repository);
    await _choosePending(tester);

    expect(_shownItems(), findsNWidgets(2));
    final listCalls = repository.listCalls;

    await _tapUndo(tester, 'a1');

    expect(repository.listCalls, listCalls + 1);
    _expectOnlyAugust19Pending(repository);
    expect(toastFinder, findsNothing);
  });

  // REQ-030: undoing in "Minhas presenças" reloads the activity list of the member
  testWidgets('should reload the member activities after undoing', (tester) async {
    final activities = FakeMemberActivityRepository();
    await _pumpPage(tester, FakeMemberAttendanceRepository()..attendances = _scenario(), activities: activities);

    expect(activities.calls, 1);

    await _tapUndo(tester, 'a1');

    expect(activities.calls, 2);
  });

  // REQ-030: filter "Todas" with pending and approved attendances: "Desfazer" only on the pending ones
  testWidgets('should show undo only on pending attendances', (tester) async {
    await _pumpPage(tester, FakeMemberAttendanceRepository()..attendances = _scenario());

    expect(_shownItems(), findsNWidgets(3));
    expect(find.text(_undoLabel), findsNWidgets(2));
    expect(_undoButton('a1'), findsOneWidget);
    expect(_undoButton('a2'), findsOneWidget);
    expect(_undoButton('a3'), findsNothing);
  });

  // REQ-023: an approved, rejected or canceled attendance: 0 "Desfazer" buttons
  for (final status in [AttendanceStatus.approved, AttendanceStatus.rejected, AttendanceStatus.canceled]) {
    testWidgets('should show no undo button when the attendance is ${status.name}', (tester) async {
      await _pumpPage(tester, FakeMemberAttendanceRepository()..attendances = [_august12(status: status)]);

      expect(_item('a1'), findsOneWidget);
      expect(_undoButton('a1'), findsNothing);
      expect(find.text(_undoLabel), findsNothing);
    });
  }

  // REQ-030: João taps "Ver mais" and undoes the 21st attendance: the list starts over from the first page
  testWidgets('should start over from the first page after undoing', (tester) async {
    // 22 attendances, so that another page still exists after one is deleted.
    final repository = FakeMemberAttendanceRepository()
      ..attendances = [
        for (var i = 0; i < 22; i++)
          _attendance(
            'a$i',
            'Evento $i',
            DateTime(2026, 10, 25 - i),
            status: i == 20 ? AttendanceStatus.pending : AttendanceStatus.approved,
          ),
      ];
    await _pumpPage(tester, repository);
    await tester.tap(find.byKey(MyAttendancesKeys.seeMore));
    await tester.pumpAndSettle();

    expect(_shownItems(), findsNWidgets(22));

    await _tapUndo(tester, 'a20');

    expect(repository.undone, ['a20']);
    expect(repository.listed.last.offset, 0);
    expect(_shownItems(), findsNWidgets(20));
    expect(_item('a20'), findsNothing);
    expect(find.text(_seeMore), findsOneWidget);
  });

  // REQ-023: the board approves before João undoes: nothing is deleted, message and reloaded list
  testWidgets('should show the not pending message and reload when the server refuses', (tester) async {
    final activities = FakeMemberActivityRepository();
    final repository = FakeMemberAttendanceRepository()
      ..attendances = [_august12()]
      ..undoResult = const Result<AttendanceUndoError?>.success(AttendanceUndoError.notPending);
    await _pumpPage(tester, repository, activities: activities);

    repository.attendances = [_august12(status: AttendanceStatus.approved)];
    await _tapUndo(tester, 'a1');

    expect(repository.undoCalls, 1);
    expect(inToast(find.text(_notPendingMessage)), findsOneWidget);
    expect(repository.listCalls, 2);
    expect(activities.calls, 2);
    expect(find.descendant(of: _item('a1'), matching: find.text('aprovada')), findsOneWidget);
    expect(find.text(_undoLabel), findsNothing);
  });

  // REQ-030: João undoes without internet or the server fails: message, no reload and the button works again
  for (final (description, failure) in <(String, Failure)>[
    ('should show the failure message and unlock the button when undo fails', const NetworkFailure()),
    ('should show the failure message of an unexpected undo error', const UnexpectedFailure()),
  ]) {
    testWidgets(description, (tester) async {
      final activities = FakeMemberActivityRepository();
      final repository = FakeMemberAttendanceRepository()
        ..attendances = [_august12()]
        ..undoResult = Result<AttendanceUndoError?>.failure(failure);
      await _pumpPage(tester, repository, activities: activities);

      await _tapUndo(tester, 'a1');

      expect(inToast(find.text(failure.message)), findsOneWidget);
      expect(repository.listCalls, 1);
      expect(activities.calls, 1);
      expect(_item('a1'), findsOneWidget);
      expect(find.text(_undoLabel), findsOneWidget);
      expect(find.text(_undoingLabel), findsNothing);
      expect(_isEnabled(tester, _undoButton('a1')), isTrue);

      await _tapUndo(tester, 'a1');

      expect(repository.undoCalls, 2);
    });
  }

  // REQ-030: João taps "Desfazer" twice while the undo is being sent: 1 call
  testWidgets('should call undo once on a double tap', (tester) async {
    final held = Completer<Result<AttendanceUndoError?>>();
    final repository = FakeMemberAttendanceRepository()
      ..attendances = [_august12()]
      ..undoHeld = held;
    await _pumpPage(tester, repository);

    await tester.tap(_undoButton('a1'));
    await tester.pump();
    await tester.tap(_undoButton('a1'), warnIfMissed: false);
    await tester.pump();

    expect(repository.undoCalls, 1);
    expect(_isEnabled(tester, _undoButton('a1')), isFalse);
    expect(find.text(_undoingLabel), findsOneWidget);
    expect(find.text(_undoLabel), findsNothing);

    held.complete(const Result<AttendanceUndoError?>.success(null));
    await tester.pumpAndSettle();

    expect(repository.undoCalls, 1);
    expect(_item('a1'), findsNothing);
  });

  // REQ-030: a screen reader hears the item as one sentence and still reaches the "Desfazer" button
  testWidgets('should keep the item sentence and expose the undo button to screen readers', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpPage(tester, FakeMemberAttendanceRepository()..attendances = [_august12()]);

    expect(tester.getSemantics(_item('a1')).getSemanticsData().label, 'Reunião de 12 de agosto — 12/08 — pendente');
    final button = tester
        .getSemantics(find.descendant(of: _undoButton('a1'), matching: find.byType(TextButton)))
        .getSemanticsData();
    expect(button.label, _undoLabel);
    expect(button.hasAction(SemanticsAction.tap), isTrue);
    semantics.dispose();
  });

  // REQ-030: with reduced motion, João undoes the one of 12/08: 1 pending less, 0 attendances on 12/08
  testWidgets('should undo with reduced motion', (tester) async {
    final repository = FakeMemberAttendanceRepository()..attendances = _scenario();
    await _pumpPage(tester, repository, reduceMotion: true);
    await _choosePending(tester);

    await _tapUndo(tester, 'a1');

    _expectOnlyAugust19Pending(repository);
  });
}
