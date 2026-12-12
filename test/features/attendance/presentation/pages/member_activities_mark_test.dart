import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekton_core/tekton_core.dart' show SuccessCheck;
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
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import '../../../../helpers/feedback_finders.dart';
import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _markLabel = 'Marcar presença';
const _markingLabel = 'Marcando...';
const _pendingLabel = 'pendente';
const _notFoundMessage = 'Este evento não está mais disponível. A lista foi atualizada.';
const _notOpenYetMessage = 'A presença só abre no dia do evento.';

final _meetingDay = DateTime(2026, 8, 5);

/// Inside the open window of the 05/08 and 09/08 activities.
final _withinDeadline = DateTime.utc(2026, 8, 20, 15);

final _portoVelhoAccess = MemberAccess(
  id: 'a1',
  clubId: 'club-modelo',
  memberId: 'mem-1',
  whatsApp: '69999990001',
  createdAt: DateTime.utc(2026, 7),
  timeZone: ClubTimeZone.portoVelho,
);

MemberActivity _item(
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
    _item('a1', 'Reunião de 5 de agosto', _meetingDay, status: status);

Future<void> _pumpPage(
  WidgetTester tester,
  FakeMemberActivityRepository activities,
  FakeMemberAttendanceRepository attendances, {
  DateTime? now,
  Result<MemberAccess?> access = const Result.success(null),
}) async {
  await pumpApp(
    tester,
    const MemberActivitiesPage(),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        memberActivityRepositoryProvider.overrideWithValue(activities),
        memberAttendanceRepositoryProvider.overrideWithValue(attendances),
        nowProvider.overrideWithValue(now ?? _withinDeadline),
        memberAccessRepositoryProvider.overrideWithValue(FakeMemberAccessRepository()..mineResult = access),
      ],
    ),
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
}

Finder _markButton(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.markButton(activityId, day));

Finder _status(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.status(activityId, day));

bool _isEnabled(WidgetTester tester, Finder button) =>
    tester.widget<TextButton>(find.descendant(of: button, matching: find.byType(TextButton))).onPressed != null;

void main() {
  // REQ-022: João marks the 05/08 meeting worth 10 points: 1 pending attendance
  testWidgets('should mark the attendance of the activity start day and show pending', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_meeting()];
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(tester, activities, attendances);

    // What the server answers once the attendance is saved.
    activities.activities = [_meeting(status: AttendanceStatus.pending)];
    await tester.tap(_markButton('a1', _meetingDay));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.calls, 1);
    expect(attendances.marked, [(activityId: 'a1', day: _meetingDay)]);
    expect(activities.calls, 2);
    expect(find.descendant(of: _status('a1', _meetingDay), matching: find.text(_pendingLabel)), findsOneWidget);
    expect(_markButton('a1', _meetingDay), findsNothing);
    expect(find.text(_markLabel), findsNothing);
  });

  // REQ-022: João opens the screen with the 05/08 attendance already pending: "pendente" and no button
  testWidgets('should show pending instead of the button when the attendance is pending', (tester) async {
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_meeting(status: AttendanceStatus.pending)],
      attendances,
    );

    expect(find.descendant(of: _status('a1', _meetingDay), matching: find.text(_pendingLabel)), findsOneWidget);
    expect(_markButton('a1', _meetingDay), findsNothing);
    expect(find.text(_markLabel), findsNothing);
    expect(attendances.calls, 0);
  });

  // REQ-022: activities without attendance offer one "Marcar presença" button each
  testWidgets('should show the mark button when there is no attendance on the day', (tester) async {
    final otherDay = DateTime(2026, 8, 9);
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_meeting(), _item('a2', 'Mutirão', otherDay)],
      attendances,
    );

    expect(find.text(_markLabel), findsNWidgets(2));
    expect(_markButton('a1', _meetingDay), findsOneWidget);
    expect(_markButton('a2', otherDay), findsOneWidget);
    expect(_isEnabled(tester, _markButton('a1', _meetingDay)), isTrue);
    expect(find.text(_pendingLabel), findsNothing);
    expect(attendances.calls, 0);
  });

  // REQ-026: João's 05/08 attendance is approved: the 05/08 activity shows "aprovada"
  testWidgets('should show approved instead of the button when the attendance is approved', (tester) async {
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_meeting(status: AttendanceStatus.approved)],
      FakeMemberAttendanceRepository(),
    );

    expect(find.byKey(MemberActivitiesKeys.tile('a1')), findsOneWidget);
    expect(_markButton('a1', _meetingDay), findsNothing);
    expect(find.text(_markLabel), findsNothing);
    expect(find.descendant(of: _status('a1', _meetingDay), matching: find.text('aprovada')), findsOneWidget);
    for (final label in [_pendingLabel, 'recusada', 'cancelada']) {
      expect(find.text(label), findsNothing);
    }
  });

  // REQ-022: a day that already has a canceled attendance offers no button and no label
  for (final status in [AttendanceStatus.canceled]) {
    testWidgets('should not offer the mark button when the day already has an attendance (${status.name})', (
      tester,
    ) async {
      await _pumpPage(
        tester,
        FakeMemberActivityRepository()..activities = [_meeting(status: status)],
        FakeMemberAttendanceRepository(),
      );

      expect(find.byKey(MemberActivitiesKeys.tile('a1')), findsOneWidget);
      expect(_markButton('a1', _meetingDay), findsNothing);
      expect(_status('a1', _meetingDay), findsNothing);
      expect(find.text(_markLabel), findsNothing);
      for (final label in [_pendingLabel, 'aprovada', 'recusada', 'cancelada']) {
        expect(find.text(label), findsNothing);
      }
    });
  }

  // REQ-021: campaign from 20 to 22/12, on 21/12 two days are open and João marks the 20th
  testWidgets('should mark the start day of a multi-day activity', (tester) async {
    final startDay = DateTime(2026, 12, 20);
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()
        ..activities = [_item('a2', 'Campanha do agasalho', startDay, endDate: DateTime(2026, 12, 22))],
      attendances,
      now: DateTime.utc(2026, 12, 21, 15),
    );

    expect(find.text(_markLabel), findsNWidgets(2));
    expect(_markButton('a2', DateTime(2026, 12, 22)), findsNothing);
    await tester.tap(_markButton('a2', startDay));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.marked, [(activityId: 'a2', day: startDay)]);
  });

  // REQ-022: João taps twice while the 05/08 mark is being saved: 1 call
  testWidgets('should call mark once when the button is tapped twice', (tester) async {
    final held = Completer<Result<AttendanceMarkError?>>();
    final attendances = FakeMemberAttendanceRepository()..held = held;
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_meeting()], attendances);

    await tester.tap(_markButton('a1', _meetingDay));
    await tester.pump();
    await tester.tap(_markButton('a1', _meetingDay), warnIfMissed: false);
    await tester.pump();

    expect(attendances.calls, 1);
    expect(_isEnabled(tester, _markButton('a1', _meetingDay)), isFalse);
    expect(find.text(_markingLabel), findsOneWidget);
    expect(find.text(_markLabel), findsNothing);

    held.complete(const Result<AttendanceMarkError?>.success(null));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.calls, 1);
  });

  // REQ-022: the server refuses the mark because the activity is gone: message and reloaded list
  testWidgets('should show the refusal message when the activity is not found', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_meeting()];
    final attendances = FakeMemberAttendanceRepository()
      ..result = const Result<AttendanceMarkError?>.success(AttendanceMarkError.activityNotFound);
    await _pumpPage(tester, activities, attendances);

    await tester.tap(_markButton('a1', _meetingDay));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.calls, 1);
    expect(inToast(find.text(_notFoundMessage)), findsOneWidget);
    expect(activities.calls, 2);
    expect(find.text(_pendingLabel), findsNothing);
    expect(_isEnabled(tester, _markButton('a1', _meetingDay)), isTrue);
  });

  // REQ-022: João marks without internet, or the server fails: message, same list and the button works again
  for (final (description, failure) in <(String, Failure)>[
    ('should show the failure and enable the button again when marking fails', const NetworkFailure()),
    ('should show the failure message of an unexpected error', const UnexpectedFailure()),
  ]) {
    testWidgets(description, (tester) async {
      final activities = FakeMemberActivityRepository()..activities = [_meeting()];
      final attendances = FakeMemberAttendanceRepository()..result = Result<AttendanceMarkError?>.failure(failure);
      await _pumpPage(tester, activities, attendances);

      await tester.tap(_markButton('a1', _meetingDay));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pumpAndSettle();

      expect(inToast(find.text(failure.message)), findsOneWidget);
      expect(activities.calls, 1);
      expect(find.text(_pendingLabel), findsNothing);
      expect(find.text(_markLabel), findsOneWidget);
      expect(find.text(_markingLabel), findsNothing);
      expect(_isEnabled(tester, _markButton('a1', _meetingDay)), isTrue);

      await tester.tap(_markButton('a1', _meetingDay));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pumpAndSettle();

      expect(attendances.calls, 2);
    });
  }

  // REQ-022: João closes the screen before the mark is answered: nothing happens afterwards
  for (final (label, answer) in <(String, Result<AttendanceMarkError?>)>[
    ('success', const Result<AttendanceMarkError?>.success(null)),
    ('refusal', const Result<AttendanceMarkError?>.success(AttendanceMarkError.activityNotFound)),
    ('failure', const Result<AttendanceMarkError?>.failure(NetworkFailure())),
  ]) {
    testWidgets('should not fail when the page is closed while marking ($label)', (tester) async {
      final held = Completer<Result<AttendanceMarkError?>>();
      final activities = FakeMemberActivityRepository()..activities = [_meeting()];
      final attendances = FakeMemberAttendanceRepository()..held = held;
      await _pumpPage(tester, activities, attendances);

      await tester.tap(_markButton('a1', _meetingDay));
      await tester.pump();
      await tester.pumpWidget(const SizedBox());
      held.complete(answer);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(attendances.calls, 1);
      expect(activities.calls, 1);
    });
  }

  // REQ-019: meeting of 05/08: at 23h59 of 04/08 on the club clock (Rondônia) there is nothing to mark
  testWidgets('should not offer the mark button before the activity day on the club clock', (tester) async {
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_meeting()],
      attendances,
      now: DateTime.utc(2026, 8, 5, 3, 59),
      access: Result.success(_portoVelhoAccess),
    );

    expect(find.byKey(MemberActivitiesKeys.tile('a1')), findsOneWidget);
    expect(_markButton('a1', _meetingDay), findsNothing);
    expect(find.text(_markLabel), findsNothing);
    expect(attendances.calls, 0);
  });

  // REQ-019: meeting of 05/08: at 0h00 of 05/08 on the club clock (Rondônia) João marks 1 pending attendance
  testWidgets('should mark at 0h00 of the activity day on the club clock', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_meeting()];
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(
      tester,
      activities,
      attendances,
      now: DateTime.utc(2026, 8, 5, 4),
      access: Result.success(_portoVelhoAccess),
    );

    activities.activities = [_meeting(status: AttendanceStatus.pending)];
    await tester.tap(_markButton('a1', _meetingDay));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.marked, [(activityId: 'a1', day: _meetingDay)]);
    expect(find.descendant(of: _status('a1', _meetingDay), matching: find.text(_pendingLabel)), findsOneWidget);
  });

  // REQ-019: the server refuses the mark because the day has not come: message and reloaded list
  testWidgets('should show the refusal message when the day has not come', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_meeting()];
    final attendances = FakeMemberAttendanceRepository()
      ..result = const Result<AttendanceMarkError?>.success(AttendanceMarkError.notOpenYet);
    await _pumpPage(tester, activities, attendances);

    await tester.tap(_markButton('a1', _meetingDay));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.calls, 1);
    expect(inToast(find.text(_notOpenYetMessage)), findsOneWidget);
    expect(activities.calls, 2);
    expect(find.text(_pendingLabel), findsNothing);
  });

  // REQ-019: while the club day is unknown no attendance is offered
  testWidgets('should not offer the mark button while the club day is unknown', (tester) async {
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_meeting()],
      attendances,
      access: const Result.failure(NetworkFailure()),
    );

    expect(find.byKey(MemberActivitiesKeys.tile('a1')), findsOneWidget);
    expect(_markButton('a1', _meetingDay), findsNothing);
    expect(find.text(_markLabel), findsNothing);
    expect(attendances.calls, 0);
  });

  // REQ-022: the mark button only shows the check after the attendance is saved
  testWidgets('should show the check on the button after a successful mark', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_meeting()];
    await _pumpPage(tester, activities, FakeMemberAttendanceRepository());

    activities.activities = [_meeting(status: AttendanceStatus.pending)];
    await tester.tap(_markButton('a1', _meetingDay));
    await tester.pump();
    await tester.pump();

    expect(find.descendant(of: _markButton('a1', _meetingDay), matching: find.byType(SuccessCheck)), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();
  });

  // REQ-022: a mark that fails or is refused shows no check
  for (final answer in [
    const Result<AttendanceMarkError?>.failure(NetworkFailure()),
    const Result<AttendanceMarkError?>.success(AttendanceMarkError.notOpenYet),
  ]) {
    testWidgets('should not show the check when the mark answers $answer', (tester) async {
      final attendances = FakeMemberAttendanceRepository()..result = answer;
      await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_meeting()], attendances);

      await tester.tap(_markButton('a1', _meetingDay));
      await tester.pump();
      await tester.pump();

      expect(attendances.calls, 1);
      expect(find.byType(SuccessCheck), findsNothing);
      await tester.pumpAndSettle();
    });
  }
}
