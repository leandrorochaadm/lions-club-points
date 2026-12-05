import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_mark_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/member_activities_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _markLabel = 'Marcar presença';
const _markingLabel = 'Marcando...';
const _opensOnDayLabel = 'A presença abre no dia do evento.';
const _pendingLabel = 'pendente';
const _undoLabel = 'Desfazer';

// Saturday.
final _dinnerDay = DateTime(2025, 12, 20);

// Noon on the São Paulo clock (UTC-3).
final _on19th = DateTime.utc(2025, 12, 19, 15);
final _on20th = DateTime.utc(2025, 12, 20, 15);

// 23:59 of 19/12 and 00:00 of 20/12 on the São Paulo clock.
final _lastMinuteOf19th = DateTime.utc(2025, 12, 20, 2, 59);
final _firstMinuteOf20th = DateTime.utc(2025, 12, 20, 3);

MemberActivity _dinner({List<Attendance> attendances = const []}) => MemberActivity(
  activity: Activity(
    id: 'j1',
    clubId: '',
    activityTypeId: '',
    typeName: 'Social',
    name: 'Jantar de confraternização',
    startDate: _dinnerDay,
    points: 10,
  ),
  attendances: attendances,
);

MemberActivity _meeting(String id, DateTime startDate, {DateTime? endDate}) => MemberActivity(
  activity: Activity(
    id: id,
    clubId: '',
    activityTypeId: '',
    typeName: 'Reunião',
    name: 'Evento $id',
    startDate: startDate,
    endDate: endDate,
    points: 10,
  ),
);

Future<void> _pumpPage(
  WidgetTester tester,
  FakeMemberActivityRepository activities, {
  required DateTime now,
  FakeMemberAttendanceRepository? attendances,
  Future<DateTime>? today,
  bool listGivenDirectly = false,
  bool settle = true,
  Size size = const Size(360, 780),
}) async {
  await pumpApp(
    tester,
    const MemberActivitiesPage(),
    size: size,
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        memberActivityRepositoryProvider.overrideWithValue(activities),
        memberAttendanceRepositoryProvider.overrideWithValue(attendances ?? FakeMemberAttendanceRepository()),
        nowProvider.overrideWithValue(now),
        memberAccessRepositoryProvider.overrideWithValue(
          FakeMemberAccessRepository()..mineResult = const Result.success(null),
        ),
        if (today != null) memberTodayProvider.overrideWith((ref) => today),
        // Skips the list rules, to render a card the list would drop or hold back.
        if (listGivenDirectly) memberActivitiesProvider.overrideWith((ref) async => activities.activities),
      ],
    ),
  );
  if (settle) await tester.pumpAndSettle();
}

Finder _card(String activityId) => find.byKey(MemberActivitiesKeys.card(activityId));

Finder _dateLine(String activityId) => find.byKey(MemberActivitiesKeys.dateLine(activityId));

Finder _row(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.day(activityId, day));

Finder _markButton(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.markButton(activityId, day));

Finder _notice(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.opensOnDayNotice(activityId, day));

Finder _within(Finder parent, String text) => find.descendant(of: parent, matching: find.text(text));

void _expectNotice(String activityId, DateTime day) {
  expect(_notice(activityId, day), findsOneWidget);
  expect(_within(_notice(activityId, day), _opensOnDayLabel), findsOneWidget);
  expect(find.descendant(of: _notice(activityId, day), matching: find.byType(Icon)), findsOneWidget);
}

void main() {
  // REQ-091 C1: Saturday dinner, 20/12, type Social: 1 line "Sábado, 20/12 · Social"
  testWidgets('should show weekday, date and type in one line', (tester) async {
    // Wider than the reference phone because the test font is much wider than the real one.
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_dinner()],
      now: _on20th,
      size: const Size(480, 780),
    );

    final weekday = _within(_dateLine('j1'), 'Sábado,');
    final dateAndType = _within(_dateLine('j1'), '20/12 · Social');
    expect(_dateLine('j1'), findsOneWidget);
    expect(weekday, findsOneWidget);
    expect(dateAndType, findsOneWidget);
    expect(tester.getCenter(weekday).dy, moreOrLessEquals(tester.getCenter(dateAndType).dy, epsilon: 1));
    expect(tester.getTopLeft(weekday).dx, lessThan(tester.getTopLeft(dateAndType).dx));
    expect(_within(_card('j1'), 'Jantar de confraternização'), findsOneWidget);
  });

  // REQ-091 C2: on 20/12 João opens the 20/12 dinner: 1 "Marcar presença" button, as wide as the card
  testWidgets('should show a card-wide mark button on the activity day', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_dinner()], now: _on20th);

    expect(find.text(_markLabel), findsOneWidget);
    expect(find.descendant(of: _card('j1'), matching: _markButton('j1', _dinnerDay)), findsOneWidget);
    expect(_notice('j1', _dinnerDay), findsNothing);
    final buttonWidth = tester.getSize(_markButton('j1', _dinnerDay)).width;
    expect(buttonWidth, moreOrLessEquals(tester.getSize(_row('j1', _dinnerDay)).width, epsilon: 0.5));
    expect(buttonWidth, greaterThan(tester.getSize(_card('j1')).width - 2 * AppTheme.space24));
  });

  // REQ-091 C3: on 19/12 João opens the 20/12 dinner: 0 "Marcar presença" buttons and 1 opening notice
  testWidgets('should show the opening notice before the activity day', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_dinner()], now: _on19th);

    expect(find.text(_markLabel), findsNothing);
    expect(_markButton('j1', _dinnerDay), findsNothing);
    expect(find.text(_opensOnDayLabel), findsOneWidget);
    _expectNotice('j1', _dinnerDay);
  });

  // REQ-091: limit between 23:59 of 19/12 and 00:00 of 20/12 on the club clock
  testWidgets('should switch from notice to button at midnight of the club', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_dinner()], now: _lastMinuteOf19th);

    _expectNotice('j1', _dinnerDay);
    expect(find.text(_markLabel), findsNothing);

    // Drops the first app, so the second one starts with its own container.
    await tester.pumpWidget(const SizedBox.shrink());
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_dinner()], now: _firstMinuteOf20th);

    expect(_markButton('j1', _dinnerDay), findsOneWidget);
    expect(find.text(_markLabel), findsOneWidget);
    expect(find.text(_opensOnDayLabel), findsNothing);
  });

  // REQ-091: campaign from 20 to 22/12/2026 on 21/12: one row per day with its weekday
  testWidgets('should label each day and show the notice on the days not open yet', (tester) async {
    final day20 = DateTime(2026, 12, 20);
    final day21 = DateTime(2026, 12, 21);
    final day22 = DateTime(2026, 12, 22);
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_meeting('a2', day20, endDate: day22)],
      now: DateTime.utc(2026, 12, 21, 15),
    );

    expect(_within(_dateLine('a2'), '20/12 a 22/12 · Reunião'), findsOneWidget);
    for (final weekday in ['Domingo,', 'Segunda,', 'Terça,']) {
      expect(_within(_dateLine('a2'), weekday), findsNothing);
    }
    expect(_within(_row('a2', day20), 'Domingo,'), findsOneWidget);
    expect(_within(_row('a2', day20), '20/12'), findsOneWidget);
    expect(_markButton('a2', day20), findsOneWidget);
    expect(_within(_row('a2', day21), 'Segunda,'), findsOneWidget);
    expect(_within(_row('a2', day21), '21/12'), findsOneWidget);
    expect(_markButton('a2', day21), findsOneWidget);
    expect(_within(_row('a2', day22), 'Terça,'), findsOneWidget);
    expect(_within(_row('a2', day22), '22/12'), findsOneWidget);
    expect(_markButton('a2', day22), findsNothing);
    _expectNotice('a2', day22);
    expect(find.text(_opensOnDayLabel), findsOneWidget);
    expect(find.text(_markLabel), findsNWidgets(2));
  });

  // REQ-091: a single-day activity shows the date only in the card line
  testWidgets('should not repeat the date in the day row of a single-day activity', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_dinner()], now: _on20th);

    final row = _row('j1', _dinnerDay);
    expect(row, findsOneWidget);
    expect(find.descendant(of: row, matching: find.textContaining('20/12')), findsNothing);
    expect(find.descendant(of: row, matching: find.textContaining('Sábado')), findsNothing);
    expect(find.text('Sábado,'), findsOneWidget);
    expect(_within(_dateLine('j1'), 'Sábado,'), findsOneWidget);
  });

  // REQ-091: 05/08/2026 activity opened on 05/09, after the deadline
  testWidgets('should show neither button nor notice after the deadline', (tester) async {
    final day = DateTime(2026, 8, 5);
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_meeting('a1', day)],
      now: DateTime.utc(2026, 9, 5, 15),
      listGivenDirectly: true,
    );

    expect(_card('a1'), findsOneWidget);
    expect(_within(_dateLine('a1'), 'Quarta,'), findsOneWidget);
    expect(find.text(_markLabel), findsNothing);
    expect(_markButton('a1', day), findsNothing);
    expect(_notice('a1', day), findsNothing);
    expect(find.text(_opensOnDayLabel), findsNothing);
  });

  // REQ-091: a day with a pending attendance keeps its status and "Desfazer", without the notice
  testWidgets('should show the status instead of the notice on a day with attendance', (tester) async {
    final attendance = Attendance(
      id: 'att-j1',
      activityId: 'j1',
      memberId: 'mem-1',
      day: _dinnerDay,
      status: AttendanceStatus.pending,
    );
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()
        ..activities = [
          _dinner(attendances: [attendance]),
        ],
      now: _on20th,
    );

    final status = find.byKey(MemberActivitiesKeys.status('j1', _dinnerDay));
    expect(_within(status, _pendingLabel), findsOneWidget);
    expect(_within(status, _undoLabel), findsOneWidget);
    expect(find.text(_markLabel), findsNothing);
    expect(_notice('j1', _dinnerDay), findsNothing);
    expect(find.text(_opensOnDayLabel), findsNothing);
  });

  // REQ-091: nothing is shown on the day while the club day is unknown
  testWidgets('should show nothing on the day while the club day is unknown', (tester) async {
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_dinner()],
      now: _on19th,
      today: Completer<DateTime>().future,
      listGivenDirectly: true,
    );

    expect(_card('j1'), findsOneWidget);
    expect(_row('j1', _dinnerDay), findsOneWidget);
    expect(find.text(_markLabel), findsNothing);
    expect(_notice('j1', _dinnerDay), findsNothing);
    expect(find.text(_opensOnDayLabel), findsNothing);
  });

  // REQ-091: one card per activity, without dividers
  testWidgets('should show one card per activity without dividers', (tester) async {
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_dinner(), _meeting('a1', DateTime(2025, 12, 10))],
      now: _on20th,
    );

    expect(_card('j1'), findsOneWidget);
    expect(_card('a1'), findsOneWidget);
    expect(find.byType(Divider), findsNothing);
    expect(tester.getBottomLeft(_card('j1')).dy, lessThan(tester.getTopLeft(_card('a1')).dy));
  });

  // REQ-091: the card button is locked while saving, so a double tap marks once
  testWidgets('should call mark once on double tap', (tester) async {
    final held = Completer<Result<AttendanceMarkError?>>();
    final attendances = FakeMemberAttendanceRepository()..held = held;
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_dinner()],
      now: _on20th,
      attendances: attendances,
    );
    final button = _markButton('j1', _dinnerDay);

    await tester.tap(button);
    await tester.pump();
    await tester.tap(button, warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(attendances.calls, 1);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
    expect(_within(button, _markingLabel), findsOneWidget);

    held.complete(const Result<AttendanceMarkError?>.success(null));
    await tester.pumpAndSettle();

    expect(attendances.marked, [(activityId: 'j1', day: _dinnerDay)]);
  });

  // REQ-091: with animations disabled the cards and the notice appear without motion
  testWidgets('should not animate when animations are disabled', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_dinner()], now: _on19th, settle: false);
    // The first frame delivers the list, the second one is the frame after it is shown.
    await tester.pump();
    await tester.pump();

    expect(_card('j1'), findsOneWidget);
    expect(find.text(_opensOnDayLabel), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
