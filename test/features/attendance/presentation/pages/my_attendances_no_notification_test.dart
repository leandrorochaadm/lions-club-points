import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/my_attendances_page.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_activity_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';

import '../../../../helpers/feedback_finders.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _tallScreen = Size(360, 6000);

final _rejected = Attendance(
  id: 'a1',
  activityId: 'e-a1',
  memberId: 'm1',
  day: DateTime(2026, 8, 5),
  status: AttendanceStatus.rejected,
  activityName: 'Reunião de 5 de agosto',
  points: 10,
);

final _approved = Attendance(
  id: 'a2',
  activityId: 'e-a2',
  memberId: 'm1',
  day: DateTime(2026, 8, 12),
  status: AttendanceStatus.approved,
  activityName: 'Reunião de 12 de agosto',
  points: 10,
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

void _expectNoNotice() {
  expect(toastFinder, findsNothing);
  expect(find.byType(MaterialBanner), findsNothing);
}

void main() {
  // REQ-032: the board rejects João's attendance of 05/08: "recusada" in My attendances
  testWidgets('should show recusada in my attendances without any notice', (tester) async {
    await _pumpPage(tester, [_rejected]);

    expect(_inItem('a1', 'recusada'), findsOneWidget);
    _expectNoNotice();
  });

  // REQ-032: the board approves João's attendance of 12/08: "aprovada" in My attendances, 0 notices to João
  testWidgets('should show aprovada in my attendances without any notice', (tester) async {
    await _pumpPage(tester, [_approved]);

    expect(_inItem('a2', 'aprovada'), findsOneWidget);
    _expectNoNotice();
  });
}
