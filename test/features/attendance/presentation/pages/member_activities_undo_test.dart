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
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_undo_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/member_activities_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import '../../../../helpers/feedback_finders.dart';
import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _undoLabel = 'Desfazer';
const _undoingLabel = 'Desfazendo...';
const _markLabel = 'Marcar presença';
const _pendingLabel = 'pendente';
const _notPendingMessage = 'Esta presença não pode mais ser desfeita. A lista foi atualizada.';

final _meetingDay = DateTime(2026, 8, 12);

// Noon on the São Paulo clock (UTC-3).
final _on12th = DateTime.utc(2026, 8, 12, 15);
final _on13th = DateTime.utc(2026, 8, 13, 15);

MemberActivity _activity(
  String id,
  String name,
  DateTime startDate, {
  DateTime? endDate,
  AttendanceStatus? status,
}) => MemberActivity(
  activity: Activity(
    id: id,
    clubId: '',
    activityTypeId: '',
    typeName: 'Reunião',
    name: name,
    startDate: startDate,
    endDate: endDate ?? startDate,
    points: 10,
  ),
  attendances: [
    if (status != null) Attendance(id: 'att-$id', activityId: id, memberId: 'mem-1', day: startDate, status: status),
  ],
);

MemberActivity _meeting({AttendanceStatus? status}) =>
    _activity('a1', 'Reunião de 12 de agosto', _meetingDay, status: status);

Future<void> _pumpPage(
  WidgetTester tester,
  FakeMemberActivityRepository activities,
  FakeMemberAttendanceRepository attendances, {
  DateTime? now,
}) async {
  await pumpApp(
    tester,
    const MemberActivitiesPage(),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        memberActivityRepositoryProvider.overrideWithValue(activities),
        memberAttendanceRepositoryProvider.overrideWithValue(attendances),
        nowProvider.overrideWithValue(now ?? _on12th),
        memberAccessRepositoryProvider.overrideWithValue(
          FakeMemberAccessRepository()..mineResult = const Result<MemberAccess?>.success(null),
        ),
      ],
    ),
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
}

Finder _undoButton(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.undoButton(activityId, day));

Finder _markButton(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.markButton(activityId, day));

Finder _status(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.status(activityId, day));

bool _isEnabled(WidgetTester tester, Finder button) =>
    tester.widget<TextButton>(find.descendant(of: button, matching: find.byType(TextButton))).onPressed != null;

void main() {
  // REQ-023: João marks the 12/08 meeting by mistake and undoes it: 0 attendances on 12/08
  testWidgets('should undo the pending attendance and show the mark button again', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_meeting(status: AttendanceStatus.pending)];
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(tester, activities, attendances);

    expect(find.descendant(of: _status('a1', _meetingDay), matching: find.text(_pendingLabel)), findsOneWidget);
    expect(find.descendant(of: _undoButton('a1', _meetingDay), matching: find.text(_undoLabel)), findsOneWidget);

    // What the server answers once the attendance is deleted.
    activities.activities = [_meeting()];
    await tester.tap(_undoButton('a1', _meetingDay));
    await tester.pumpAndSettle();

    expect(attendances.undone, ['att-a1']);
    expect(activities.calls, 2);
    expect(find.text(_pendingLabel), findsNothing);
    expect(find.text(_undoLabel), findsNothing);
    expect(_markButton('a1', _meetingDay), findsOneWidget);
    expect(find.text(_markLabel), findsOneWidget);
    expect(toastFinder, findsNothing);
  });

  // REQ-023: João's attendance of 12/08 is already approved: 0 "Desfazer" buttons
  testWidgets('should show no undo button when the attendance is approved', (tester) async {
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_meeting(status: AttendanceStatus.approved)],
      FakeMemberAttendanceRepository(),
    );

    expect(find.byKey(MemberActivitiesKeys.tile('a1')), findsOneWidget);
    expect(_undoButton('a1', _meetingDay), findsNothing);
    expect(find.text(_undoLabel), findsNothing);
  });

  // REQ-023: a rejected or canceled attendance offers no "Desfazer" button either
  for (final status in [AttendanceStatus.rejected, AttendanceStatus.canceled]) {
    testWidgets('should show no undo button when the attendance is ${status.name}', (tester) async {
      await _pumpPage(
        tester,
        FakeMemberActivityRepository()..activities = [_meeting(status: status)],
        FakeMemberAttendanceRepository(),
      );

      expect(_undoButton('a1', _meetingDay), findsNothing);
      expect(find.text(_undoLabel), findsNothing);
    });
  }

  // REQ-023: João undoes the 12/08 attendance and marks it again on 13/08: 1 pending attendance
  testWidgets('should mark again after undoing', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_meeting(status: AttendanceStatus.pending)];
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(tester, activities, attendances, now: _on13th);

    activities.activities = [_meeting()];
    await tester.tap(_undoButton('a1', _meetingDay));
    await tester.pumpAndSettle();

    activities.activities = [_meeting(status: AttendanceStatus.pending)];
    await tester.tap(_markButton('a1', _meetingDay));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.undone, ['att-a1']);
    expect(attendances.marked, [(activityId: 'a1', day: _meetingDay)]);
    expect(find.text(_pendingLabel), findsOneWidget);
    expect(_undoButton('a1', _meetingDay), findsOneWidget);
    expect(_markButton('a1', _meetingDay), findsNothing);
  });

  // REQ-023: the board approves while João is undoing: nothing is deleted, message and reloaded list
  testWidgets('should show the not pending message and reload when the server refuses', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_meeting(status: AttendanceStatus.pending)];
    final attendances = FakeMemberAttendanceRepository()
      ..undoResult = const Result<AttendanceUndoError?>.success(AttendanceUndoError.notPending);
    await _pumpPage(tester, activities, attendances);

    activities.activities = [_meeting(status: AttendanceStatus.approved)];
    await tester.tap(_undoButton('a1', _meetingDay));
    await tester.pumpAndSettle();

    expect(attendances.undoCalls, 1);
    expect(inToast(find.text(_notPendingMessage)), findsOneWidget);
    expect(activities.calls, 2);
    expect(find.text(_undoLabel), findsNothing);
    expect(find.text(_pendingLabel), findsNothing);
  });

  // REQ-023: João taps "Desfazer" twice while the undo is being sent: 1 call
  testWidgets('should call undo once on a double tap', (tester) async {
    final held = Completer<Result<AttendanceUndoError?>>();
    final attendances = FakeMemberAttendanceRepository()..undoHeld = held;
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_meeting(status: AttendanceStatus.pending)],
      attendances,
    );

    await tester.tap(_undoButton('a1', _meetingDay));
    await tester.pump();
    await tester.tap(_undoButton('a1', _meetingDay), warnIfMissed: false);
    await tester.pump();

    expect(attendances.undoCalls, 1);
    expect(_isEnabled(tester, _undoButton('a1', _meetingDay)), isFalse);
    expect(find.text(_undoingLabel), findsOneWidget);
    expect(find.text(_undoLabel), findsNothing);

    held.complete(const Result<AttendanceUndoError?>.success(null));
    await tester.pumpAndSettle();

    expect(attendances.undoCalls, 1);
  });

  // REQ-023: João undoes without internet, the server fails or the year is closed: message and the button works again
  for (final (description, failure) in <(String, Failure)>[
    ('should show the failure message and unlock the button when undo fails', const NetworkFailure()),
    ('should show the failure message of an unexpected undo error', const UnexpectedFailure()),
  ]) {
    testWidgets(description, (tester) async {
      final activities = FakeMemberActivityRepository()..activities = [_meeting(status: AttendanceStatus.pending)];
      final attendances = FakeMemberAttendanceRepository()..undoResult = Result<AttendanceUndoError?>.failure(failure);
      await _pumpPage(tester, activities, attendances);

      await tester.tap(_undoButton('a1', _meetingDay));
      await tester.pumpAndSettle();

      expect(inToast(find.text(failure.message)), findsOneWidget);
      expect(activities.calls, 1);
      expect(find.text(_pendingLabel), findsOneWidget);
      expect(find.text(_undoLabel), findsOneWidget);
      expect(find.text(_undoingLabel), findsNothing);
      expect(_isEnabled(tester, _undoButton('a1', _meetingDay)), isTrue);

      await tester.tap(_undoButton('a1', _meetingDay));
      await tester.pumpAndSettle();

      expect(attendances.undoCalls, 2);
    });
  }

  // REQ-023: campaign from 20 to 22/12 pending on the 20th and nothing on the 21st: 1 "Desfazer" button, on the 20th
  testWidgets('should show undo only on the pending day of a multi-day activity', (tester) async {
    final day20 = DateTime(2026, 12, 20);
    final day21 = DateTime(2026, 12, 21);
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()
        ..activities = [
          _activity(
            'a2',
            'Campanha do agasalho',
            day20,
            endDate: DateTime(2026, 12, 22),
            status: AttendanceStatus.pending,
          ),
        ],
      FakeMemberAttendanceRepository(),
      now: DateTime.utc(2026, 12, 21, 15),
    );

    expect(find.text(_undoLabel), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(MemberActivitiesKeys.day('a2', day20)), matching: _undoButton('a2', day20)),
      findsOneWidget,
    );
    expect(_undoButton('a2', day21), findsNothing);
    expect(_markButton('a2', day21), findsOneWidget);
  });
}
