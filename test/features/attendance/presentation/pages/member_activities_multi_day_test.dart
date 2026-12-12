import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/member_activities_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import 'package:tekton_core/tekton_core.dart' show AppButton;
import '../../../../helpers/feedback_finders.dart';
import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _markLabel = 'Marcar presença';
const _markingLabel = 'Marcando...';
const _pendingLabel = 'pendente';
const _emptyMessage = 'Nenhum evento aberto para marcar presença agora.';
const _notActivityDayMessage = 'Este dia não faz parte do evento.';

final _day20 = DateTime(2026, 12, 20);
final _day21 = DateTime(2026, 12, 21);
final _day22 = DateTime(2026, 12, 22);
final _days = [_day20, _day21, _day22];

// Noon on the São Paulo clock (UTC-3).
final _on20th = DateTime.utc(2026, 12, 20, 15);
final _on21st = DateTime.utc(2026, 12, 21, 15);
final _onJanuary21st = DateTime.utc(2027, 1, 21, 15);
final _onJanuary22nd = DateTime.utc(2027, 1, 22, 15);

MemberActivity _campaign({List<Attendance> attendances = const []}) => MemberActivity(
  activity: Activity(
    id: 'a2',
    clubId: '',
    activityTypeId: '',
    typeName: 'Reunião',
    name: 'Campanha do agasalho',
    startDate: _day20,
    endDate: _day22,
    points: 10,
  ),
  attendances: attendances,
);

Attendance _attendance(DateTime day, AttendanceStatus status) =>
    Attendance(id: 'att-a2-${day.day}', activityId: 'a2', memberId: 'mem-1', day: day, status: status);

Future<void> _pumpPage(
  WidgetTester tester,
  FakeMemberActivityRepository activities,
  FakeMemberAttendanceRepository attendances, {
  required DateTime now,
  Result<MemberAccess?> access = const Result.success(null),
  Future<DateTime>? today,
}) async {
  await pumpApp(
    tester,
    const MemberActivitiesPage(),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        memberActivityRepositoryProvider.overrideWithValue(activities),
        memberAttendanceRepositoryProvider.overrideWithValue(attendances),
        nowProvider.overrideWithValue(now),
        memberAccessRepositoryProvider.overrideWithValue(
          FakeMemberAccessRepository()..mineResult = access,
        ),
        if (today != null) ...[
          memberTodayProvider.overrideWith((ref) => today),
          // The list waits for the club day, so it is given directly to render the page while the day loads.
          memberActivitiesProvider.overrideWith((ref) async => activities.activities),
        ],
      ],
    ),
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
}

Finder _row(DateTime day) => find.byKey(MemberActivitiesKeys.day('a2', day));

Finder _markButton(DateTime day) => find.byKey(MemberActivitiesKeys.markButton('a2', day));

Finder _status(DateTime day) => find.byKey(MemberActivitiesKeys.status('a2', day));

Finder _inRow(DateTime day, String text) => find.descendant(of: _row(day), matching: find.text(text));

bool _isEnabled(WidgetTester tester, Finder button) =>
    tester.widget<TextButton>(find.descendant(of: button, matching: find.byType(TextButton))).onPressed != null;

void _expectThreeDatedRows() {
  expect(_inRow(_day20, '20/12'), findsOneWidget);
  expect(_inRow(_day21, '21/12'), findsOneWidget);
  expect(_inRow(_day22, '22/12'), findsOneWidget);
}

void main() {
  // REQ-021: campaign from 20 to 22/12, on 20/12 only the 20th is open
  testWidgets('should offer only the 20th on 12/20', (tester) async {
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_campaign()],
      FakeMemberAttendanceRepository(),
      now: _on20th,
    );

    _expectThreeDatedRows();
    expect(tester.getTopLeft(_row(_day20)).dy, lessThan(tester.getTopLeft(_row(_day21)).dy));
    expect(tester.getTopLeft(_row(_day21)).dy, lessThan(tester.getTopLeft(_row(_day22)).dy));
    expect(find.text(_markLabel), findsOneWidget);
    expect(find.descendant(of: _row(_day20), matching: _markButton(_day20)), findsOneWidget);
  });

  // REQ-021: on 20/12 João tries to mark the 21st: 0 attendances on the 21st
  testWidgets('should not offer the 21st on 12/20', (tester) async {
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_campaign()], attendances, now: _on20th);

    expect(_row(_day21), findsOneWidget);
    expect(_markButton(_day21), findsNothing);
    expect(find.descendant(of: _row(_day21), matching: find.byType(AppButton)), findsNothing);
    expect(_status(_day21), findsNothing);
    expect(attendances.calls, 0);
  });

  // REQ-021: on 21/12 João marks the 21st: 1 pending attendance on the 21st
  testWidgets('should mark the 21st and show it pending on 12/21', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_campaign()];
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(tester, activities, attendances, now: _on21st);

    // What the server answers once the attendance is saved.
    activities.activities = [
      _campaign(attendances: [_attendance(_day21, AttendanceStatus.pending)]),
    ];
    await tester.tap(_markButton(_day21));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.marked, [(activityId: 'a2', day: _day21)]);
    expect(activities.calls, 2);
    expect(find.descendant(of: _status(_day21), matching: find.text(_pendingLabel)), findsOneWidget);
    expect(find.text(_pendingLabel), findsOneWidget);
    expect(_markButton(_day21), findsNothing);
    expect(_markButton(_day20), findsOneWidget);
    expect(_markButton(_day22), findsNothing);
  });

  // REQ-021: campaign from 20 to 22/12, João marks the 20th on 21/01: 1 pending attendance
  testWidgets('should mark the 20th on 01/21', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_campaign()];
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(tester, activities, attendances, now: _onJanuary21st);

    expect(find.text(_markLabel), findsNWidgets(3));
    for (final day in _days) {
      expect(_markButton(day), findsOneWidget);
    }

    activities.activities = [
      _campaign(attendances: [_attendance(_day20, AttendanceStatus.pending)]),
    ];
    await tester.tap(_markButton(_day20));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.marked, [(activityId: 'a2', day: _day20)]);
    expect(find.descendant(of: _status(_day20), matching: find.text(_pendingLabel)), findsOneWidget);
    expect(find.text(_pendingLabel), findsOneWidget);
  });

  // REQ-021: campaign from 20 to 22/12, on 22/01: 0 activities of the campaign in the list
  testWidgets('should not list the campaign on 01/22', (tester) async {
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_campaign()],
      attendances,
      now: _onJanuary22nd,
    );

    expect(find.text(_emptyMessage), findsOneWidget);
    expect(find.byKey(MemberActivitiesKeys.tile('a2')), findsNothing);
    for (final day in _days) {
      expect(_row(day), findsNothing);
    }
    expect(find.text(_markLabel), findsNothing);
    expect(attendances.calls, 0);
  });

  // REQ-021: a single-day activity (05/08) keeps one row, without repeating the date
  testWidgets('should keep one row without a date for a single-day activity', (tester) async {
    final day = DateTime(2026, 8, 5);
    final meeting = MemberActivity(
      activity: Activity(
        id: 'a1',
        clubId: '',
        activityTypeId: '',
        typeName: 'Reunião',
        name: 'Reunião de 5 de agosto',
        startDate: day,
        points: 10,
      ),
    );
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [meeting],
      FakeMemberAttendanceRepository(),
      now: DateTime.utc(2026, 8, 20, 15),
    );

    final row = find.byKey(MemberActivitiesKeys.day('a1', day));
    expect(row, findsOneWidget);
    expect(find.descendant(of: row, matching: find.textContaining('05/08')), findsNothing);
    expect(find.text('05/08'), findsNothing);
    expect(find.textContaining('05/08 · Reunião'), findsOneWidget);
    expect(find.text(_markLabel), findsOneWidget);
    expect(find.descendant(of: row, matching: find.byKey(MemberActivitiesKeys.markButton('a1', day))), findsOneWidget);
  });

  // REQ-026: campaign from 20 to 22/12, on 21/12 the 20th is approved: it shows "aprovada", the other days go on
  testWidgets('should show approved on the decided day and keep the other days open', (tester) async {
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()
        ..activities = [
          _campaign(attendances: [_attendance(_day20, AttendanceStatus.approved)]),
        ],
      FakeMemberAttendanceRepository(),
      now: _on21st,
    );

    expect(find.descendant(of: _status(_day20), matching: find.text('aprovada')), findsOneWidget);
    expect(_markButton(_day20), findsNothing);
    expect(_markButton(_day21), findsOneWidget);
    expect(_markButton(_day22), findsNothing);
    expect(_status(_day21), findsNothing);
    expect(_status(_day22), findsNothing);
  });

  // REQ-021: a day with a canceled attendance offers nothing, the other days go on
  for (final status in [AttendanceStatus.canceled]) {
    testWidgets('should leave a day with a decided attendance without button (${status.name})', (tester) async {
      await _pumpPage(
        tester,
        FakeMemberActivityRepository()
          ..activities = [
            _campaign(attendances: [_attendance(_day20, status)]),
          ],
        FakeMemberAttendanceRepository(),
        now: _on21st,
      );

      expect(_inRow(_day20, '20/12'), findsOneWidget);
      expect(_markButton(_day20), findsNothing);
      expect(_status(_day20), findsNothing);
      for (final label in [_pendingLabel, 'aprovada', 'recusada', 'cancelada']) {
        expect(find.text(label), findsNothing);
      }
      expect(_markButton(_day21), findsOneWidget);
      expect(_markButton(_day22), findsNothing);
    });
  }

  // REQ-021: João taps the 21st twice while it is being saved: 1 call and only the 21st is locked
  testWidgets('should call mark once when the 21st is tapped twice', (tester) async {
    final held = Completer<Result<AttendanceMarkError?>>();
    final attendances = FakeMemberAttendanceRepository()..held = held;
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_campaign()], attendances, now: _on21st);

    await tester.tap(_markButton(_day21));
    await tester.pump();
    await tester.tap(_markButton(_day21), warnIfMissed: false);
    await tester.pump();

    expect(attendances.calls, 1);
    expect(_isEnabled(tester, _markButton(_day21)), isFalse);
    expect(_inRow(_day21, _markingLabel), findsOneWidget);
    expect(find.text(_markingLabel), findsOneWidget);
    expect(_isEnabled(tester, _markButton(_day20)), isTrue);
    expect(_inRow(_day20, _markLabel), findsOneWidget);

    held.complete(const Result<AttendanceMarkError?>.success(null));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.marked, [(activityId: 'a2', day: _day21)]);
  });

  // REQ-021: the server refuses a day that is not of the activity: message and reloaded list
  testWidgets('should show the refusal message of the day', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_campaign()];
    final attendances = FakeMemberAttendanceRepository()
      ..result = const Result<AttendanceMarkError?>.success(AttendanceMarkError.notActivityDay);
    await _pumpPage(tester, activities, attendances, now: _on21st);

    await tester.tap(_markButton(_day21));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.marked, [(activityId: 'a2', day: _day21)]);
    expect(inToast(find.text(_notActivityDayMessage)), findsOneWidget);
    expect(activities.calls, 2);
    expect(find.text(_pendingLabel), findsNothing);
  });

  // REQ-021: João marks the 21st without internet: message, same list and the button works again
  testWidgets('should show the failure and unlock the 21st', (tester) async {
    const failure = NetworkFailure();
    final activities = FakeMemberActivityRepository()..activities = [_campaign()];
    final attendances = FakeMemberAttendanceRepository()..result = const Result<AttendanceMarkError?>.failure(failure);
    await _pumpPage(tester, activities, attendances, now: _on21st);

    await tester.tap(_markButton(_day21));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.marked, [(activityId: 'a2', day: _day21)]);
    expect(inToast(find.text(failure.message)), findsOneWidget);
    expect(activities.calls, 1);
    expect(find.text(_pendingLabel), findsNothing);
    expect(find.text(_markingLabel), findsNothing);
    expect(_isEnabled(tester, _markButton(_day21)), isTrue);
  });

  // REQ-021: while the club day is unknown (loading or failed) no day is offered
  for (final isLoading in [true, false]) {
    testWidgets('should offer no button while the club day is unknown (${isLoading ? 'loading' : 'error'})', (
      tester,
    ) async {
      final attendances = FakeMemberAttendanceRepository();
      await _pumpPage(
        tester,
        FakeMemberActivityRepository()..activities = [_campaign()],
        attendances,
        now: _on21st,
        today: isLoading ? Completer<DateTime>().future : null,
        access: isLoading ? const Result.success(null) : const Result.failure(NetworkFailure()),
      );

      _expectThreeDatedRows();
      expect(find.text(_markLabel), findsNothing);
      for (final day in _days) {
        expect(_markButton(day), findsNothing);
      }
      expect(attendances.calls, 0);
    });
  }
}
