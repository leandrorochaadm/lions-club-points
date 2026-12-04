import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/my_attendances_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';

import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _tallScreen = Size(360, 6000);

Attendance _attendance({
  String id = 'a1',
  String name = 'Reunião de 5 de agosto',
  DateTime? day,
  AttendanceStatus status = AttendanceStatus.approved,
  int? points = 10,
}) => Attendance(
  id: id,
  activityId: 'e-$id',
  memberId: 'm1',
  day: day ?? DateTime(2026, 8, 5),
  status: status,
  activityName: name,
  points: points,
);

Future<void> _pumpPage(WidgetTester tester, List<Attendance> attendances) async {
  await pumpApp(
    tester,
    const MyAttendancesPage(),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        memberAttendanceRepositoryProvider.overrideWithValue(
          FakeMemberAttendanceRepository()..attendances = attendances,
        ),
        memberActivityRepositoryProvider.overrideWithValue(FakeMemberActivityRepository()),
      ],
    ),
    size: _tallScreen,
  );
  await tester.pumpAndSettle();
}

Finder _inItem(String attendanceId, String text) =>
    find.descendant(of: find.byKey(MyAttendancesKeys.item(attendanceId)), matching: find.text(text));

void _expectItem(String attendanceId, {required String name, required String date, required String status}) {
  expect(_inItem(attendanceId, name), findsOneWidget);
  expect(_inItem(attendanceId, date), findsOneWidget);
  expect(_inItem(attendanceId, status), findsOneWidget);
  expect(
    find.descendant(of: find.byKey(MyAttendancesKeys.date(attendanceId)), matching: find.text(date), matchRoot: true),
    findsOneWidget,
  );
}

Color? _pointsColor(WidgetTester tester, String attendanceId) =>
    tester.widget<Text>(find.byKey(MyAttendancesKeys.points(attendanceId))).style?.color;

ColorScheme _colors(WidgetTester tester, String attendanceId) =>
    Theme.of(tester.element(find.byKey(MyAttendancesKeys.points(attendanceId)))).colorScheme;

void _expectNormalPoints(WidgetTester tester, String attendanceId) {
  final colors = _colors(tester, attendanceId);
  expect(colors.onSurface, isNot(colors.onSurfaceVariant));
  expect(_pointsColor(tester, attendanceId), colors.onSurface);
}

void _expectGrayPoints(WidgetTester tester, String attendanceId) {
  final colors = _colors(tester, attendanceId);
  expect(colors.onSurface, isNot(colors.onSurfaceVariant));
  expect(_pointsColor(tester, attendanceId), colors.onSurfaceVariant);
}

void main() {
  // REQ-029: meeting of 05/08 approved: "Reunião de 5 de agosto — 05/08 — aprovada — 10 pontos", in normal color
  testWidgets('should show name, date, status and points in normal color when approved', (tester) async {
    await _pumpPage(tester, [_attendance()]);

    _expectItem('a1', name: 'Reunião de 5 de agosto', date: '05/08', status: 'aprovada');
    expect(_inItem('a1', '10 pontos'), findsOneWidget);
    _expectNormalPoints(tester, 'a1');
  });

  // REQ-029: campaign of 09/08 rejected: "Campanha de 9 de agosto — 09/08 — recusada — 10 pontos", in gray
  testWidgets('should show the points in gray when rejected', (tester) async {
    await _pumpPage(tester, [
      _attendance(name: 'Campanha de 9 de agosto', day: DateTime(2026, 8, 9), status: AttendanceStatus.rejected),
    ]);

    _expectItem('a1', name: 'Campanha de 9 de agosto', date: '09/08', status: 'recusada');
    expect(_inItem('a1', '10 pontos'), findsOneWidget);
    _expectGrayPoints(tester, 'a1');
  });

  // REQ-029: meeting of 12/08 canceled: "Reunião de 12 de agosto — 12/08 — cancelada — 10 pontos", in gray
  testWidgets('should show the points in gray when canceled', (tester) async {
    await _pumpPage(tester, [
      _attendance(name: 'Reunião de 12 de agosto', day: DateTime(2026, 8, 12), status: AttendanceStatus.canceled),
    ]);

    _expectItem('a1', name: 'Reunião de 12 de agosto', date: '12/08', status: 'cancelada');
    expect(_inItem('a1', '10 pontos'), findsOneWidget);
    _expectGrayPoints(tester, 'a1');
  });

  // REQ-029: meeting of 12/08 pending: "Reunião de 12 de agosto — 12/08 — pendente — 10 pontos", in gray
  testWidgets('should show the points in gray when pending', (tester) async {
    await _pumpPage(tester, [
      _attendance(name: 'Reunião de 12 de agosto', day: DateTime(2026, 8, 12), status: AttendanceStatus.pending),
    ]);

    _expectItem('a1', name: 'Reunião de 12 de agosto', date: '12/08', status: 'pendente');
    expect(_inItem('a1', '10 pontos'), findsOneWidget);
    _expectGrayPoints(tester, 'a1');
  });

  // REQ-029: approved activity worth 1 point: "1 ponto", in the singular
  testWidgets('should show one point in the singular', (tester) async {
    await _pumpPage(tester, [_attendance(points: 1)]);

    expect(_inItem('a1', '1 ponto'), findsOneWidget);
  });

  // REQ-029: attendance without points: no points text, name, date and status still shown
  testWidgets('should hide the points when they are missing', (tester) async {
    await _pumpPage(tester, [_attendance(points: null)]);

    _expectItem('a1', name: 'Reunião de 5 de agosto', date: '05/08', status: 'aprovada');
    expect(find.byKey(MyAttendancesKeys.points('a1')), findsNothing);
    expect(
      find.descendant(of: find.byKey(MyAttendancesKeys.item('a1')), matching: find.textContaining('ponto')),
      findsNothing,
    );
  });

  // REQ-029: approved and rejected attendances in the same list: the approved one in normal color, the rejected one
  // in gray
  testWidgets('should color each item by its own status', (tester) async {
    await _pumpPage(tester, [
      _attendance(
        id: 'a2',
        name: 'Campanha de 9 de agosto',
        day: DateTime(2026, 8, 9),
        status: AttendanceStatus.rejected,
      ),
      _attendance(),
    ]);

    _expectItem('a1', name: 'Reunião de 5 de agosto', date: '05/08', status: 'aprovada');
    _expectItem('a2', name: 'Campanha de 9 de agosto', date: '09/08', status: 'recusada');
    _expectNormalPoints(tester, 'a1');
    _expectGrayPoints(tester, 'a2');
  });

  // REQ-029: a screen reader reads the item as one sentence: "Reunião de 5 de agosto — 05/08 — aprovada — 10 pontos"
  testWidgets('should read the item as one sentence', (tester) async {
    final semantics = tester.ensureSemantics();
    await _pumpPage(tester, [_attendance()]);

    expect(
      tester.getSemantics(find.byKey(MyAttendancesKeys.item('a1'))).getSemanticsData().label,
      'Reunião de 5 de agosto — 05/08 — aprovada — 10 pontos',
    );
    semantics.dispose();
  });
}
