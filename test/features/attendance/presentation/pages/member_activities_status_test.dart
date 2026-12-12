import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/member_activities_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import 'package:tekton_core/tekton_core.dart' show AppListTile;
import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _markLabel = 'Marcar presença';
const _undoLabel = 'Desfazer';
const _pendingLabel = 'pendente';
const _approvedLabel = 'aprovada';
const _rejectedLabel = 'recusada';
const _canceledLabel = 'cancelada';
const _allLabels = [_pendingLabel, _approvedLabel, _rejectedLabel, _canceledLabel];
const _rejectedMessage = 'Sua presença foi recusada. Fale com a diretoria.';
const _emptyMessage = 'Nenhum evento aberto para marcar presença agora.';

final _august5th = DateTime(2026, 8, 5);
final _august9th = DateTime(2026, 8, 9);
final _august12th = DateTime(2026, 8, 12);
final _day20 = DateTime(2026, 12, 20);
final _day21 = DateTime(2026, 12, 21);
final _day22 = DateTime(2026, 12, 22);

// Noon on the São Paulo clock (UTC-3).
final _onAugust20th = DateTime.utc(2026, 8, 20, 15);
final _onDecember21st = DateTime.utc(2026, 12, 21, 15);

MemberActivity _item(
  String id,
  String name,
  DateTime startDate, {
  DateTime? endDate,
  List<Attendance> attendances = const [],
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
  attendances: attendances,
);

Attendance _attendance(String activityId, DateTime day, AttendanceStatus status) =>
    Attendance(id: 'att-$activityId-${day.day}', activityId: activityId, memberId: 'mem-1', day: day, status: status);

MemberActivity _meeting5th(AttendanceStatus status) =>
    _item('a1', 'Reunião de 5 de agosto', _august5th, attendances: [_attendance('a1', _august5th, status)]);

MemberActivity _meeting9th(AttendanceStatus status) =>
    _item('a2', 'Reunião de 9 de agosto', _august9th, attendances: [_attendance('a2', _august9th, status)]);

MemberActivity _meeting12th(AttendanceStatus status) =>
    _item('a3', 'Reunião de 12 de agosto', _august12th, attendances: [_attendance('a3', _august12th, status)]);

Future<ProviderContainer> _pumpPage(
  WidgetTester tester,
  FakeMemberActivityRepository activities, {
  DateTime? now,
  Size size = const Size(360, 780),
}) async {
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      memberActivityRepositoryProvider.overrideWithValue(activities),
      memberAttendanceRepositoryProvider.overrideWithValue(FakeMemberAttendanceRepository()),
      nowProvider.overrideWithValue(now ?? _onAugust20th),
      memberAccessRepositoryProvider.overrideWithValue(
        FakeMemberAccessRepository()..mineResult = const Result.success(null),
      ),
    ],
  );
  await pumpApp(
    tester,
    const MemberActivitiesPage(),
    container: container,
    size: size,
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
  return container;
}

Finder _tile(String activityId) => find.byKey(MemberActivitiesKeys.tile(activityId));

Finder _row(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.day(activityId, day));

Finder _status(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.status(activityId, day));

Finder _markButton(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.markButton(activityId, day));

Finder _undoButton(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.undoButton(activityId, day));

Finder _inStatus(String activityId, DateTime day, String text) =>
    find.descendant(of: _status(activityId, day), matching: find.text(text));

void main() {
  // REQ-026: João's 05/08 attendance is approved: the 05/08 activity shows "aprovada"
  testWidgets('should show approved when the attendance of 05/08 is approved', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_meeting5th(AttendanceStatus.approved)]);

    expect(_tile('a1'), findsOneWidget);
    expect(_inStatus('a1', _august5th, _approvedLabel), findsOneWidget);
    expect(find.text(_approvedLabel), findsOneWidget);
    expect(find.text(_markLabel), findsNothing);
    expect(find.text(_undoLabel), findsNothing);
  });

  // REQ-026: João's 12/08 attendance is pending: the 12/08 activity shows "pendente"
  testWidgets('should show pending when the attendance of 12/08 is pending', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_meeting12th(AttendanceStatus.pending)]);

    expect(_tile('a3'), findsOneWidget);
    expect(_inStatus('a3', _august12th, _pendingLabel), findsOneWidget);
    expect(find.text(_pendingLabel), findsOneWidget);
    expect(_undoButton('a3', _august12th), findsOneWidget);
    expect(_markButton('a3', _august12th), findsNothing);
  });

  // REQ-026: list without an open activity: "Nenhum evento aberto para marcar presença agora.", 0 activities
  testWidgets('should show the empty message when no activity is open', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository());

    expect(find.text(_emptyMessage), findsOneWidget);
    expect(find.byType(AppListTile), findsNothing);
  });

  // REQ-026: a rejected attendance shows "rejected" with the rejection notice and no button
  testWidgets('should show rejected with the notice when the attendance is rejected', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_meeting5th(AttendanceStatus.rejected)]);

    expect(_inStatus('a1', _august5th, _rejectedLabel), findsOneWidget);
    expect(_inStatus('a1', _august5th, _rejectedMessage), findsOneWidget);
    expect(find.text(_rejectedMessage), findsOneWidget);
    expect(_markButton('a1', _august5th), findsNothing);
    expect(_undoButton('a1', _august5th), findsNothing);
  });

  // REQ-026: approved 05/08, pending 12/08 and rejected 09/08 in the same list: each activity shows its own status
  testWidgets('should show each status in its own activity', (tester) async {
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()
        ..activities = [
          _meeting5th(AttendanceStatus.approved),
          _meeting12th(AttendanceStatus.pending),
          _meeting9th(AttendanceStatus.rejected),
        ],
    );

    expect(_inStatus('a1', _august5th, _approvedLabel), findsOneWidget);
    expect(_inStatus('a3', _august12th, _pendingLabel), findsOneWidget);
    expect(_inStatus('a2', _august9th, _rejectedLabel), findsOneWidget);
    for (final label in [_approvedLabel, _pendingLabel, _rejectedLabel]) {
      expect(find.text(label), findsOneWidget);
    }
  });

  // REQ-026: campaign from 20 to 22/12, on 21/12: the 20th is approved, the 21st pending and the 22nd still closed
  testWidgets('should show the status of each day of a multi-day activity', (tester) async {
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()
        ..activities = [
          _item(
            'a2',
            'Campanha do agasalho',
            _day20,
            endDate: _day22,
            attendances: [
              _attendance('a2', _day20, AttendanceStatus.approved),
              _attendance('a2', _day21, AttendanceStatus.pending),
            ],
          ),
        ],
      now: _onDecember21st,
    );

    expect(_inStatus('a2', _day20, _approvedLabel), findsOneWidget);
    expect(_inStatus('a2', _day21, _pendingLabel), findsOneWidget);
    expect(_row('a2', _day22), findsOneWidget);
    expect(_status('a2', _day22), findsNothing);
    for (final label in _allLabels) {
      expect(find.descendant(of: _row('a2', _day22), matching: find.text(label)), findsNothing);
    }
    expect(find.text(_markLabel), findsNothing);
  });

  // REQ-026: an open day without attendance shows no status, only the mark button
  testWidgets('should show no status on a day without attendance', (tester) async {
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_item('a1', 'Reunião de 5 de agosto', _august5th)],
    );

    expect(_markButton('a1', _august5th), findsOneWidget);
    expect(find.text(_markLabel), findsOneWidget);
    expect(_status('a1', _august5th), findsNothing);
    for (final label in _allLabels) {
      expect(find.text(label), findsNothing);
    }
  });

  // REQ-026: the board approves the 12/08 attendance and the list reloads: "pending" becomes "approved"
  testWidgets('should switch from pending to approved when the list reloads', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_meeting12th(AttendanceStatus.pending)];
    final container = await _pumpPage(tester, activities);

    activities.activities = [_meeting12th(AttendanceStatus.approved)];
    container.invalidate(memberActivitiesProvider);
    await tester.pumpAndSettle();

    expect(activities.calls, 2);
    expect(_inStatus('a3', _august12th, _approvedLabel), findsOneWidget);
    expect(find.text(_pendingLabel), findsNothing);
    expect(find.text(_undoLabel), findsNothing);
  });

  // REQ-026: pending attendance on a 320 px screen with double font size: status and undo button without overflow
  testWidgets('should not overflow with a large font', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_meeting12th(AttendanceStatus.pending)],
      size: const Size(320, 780),
    );

    expect(tester.takeException(), isNull);
    expect(_inStatus('a3', _august12th, _pendingLabel), findsOneWidget);
    expect(_undoButton('a3', _august12th), findsOneWidget);
  });
}
