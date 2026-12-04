import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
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
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _alreadyMarkedMessage = 'Sua presença neste dia já foi registrada. A lista foi atualizada.';

final _day20 = DateTime(2026, 12, 20);
final _day21 = DateTime(2026, 12, 21);
final _day22 = DateTime(2026, 12, 22);

// Noon on the São Paulo clock (UTC-3).
final _on22nd = DateTime.utc(2026, 12, 22, 15);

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
          FakeMemberAccessRepository()..mineResult = const Result.success(null),
        ),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

Finder _row(DateTime day) => find.byKey(MemberActivitiesKeys.day('a2', day));

Finder _markButton(DateTime day) => find.byKey(MemberActivitiesKeys.markButton('a2', day));

void main() {
  // REQ-024: campaign from 12/20 to 12/22, the board registered João on the 20th: only the 21st and 22nd may be marked
  testWidgets('should offer the button only on the days without attendance', (tester) async {
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()
        ..activities = [
          _campaign(attendances: [_attendance(_day20, AttendanceStatus.approved)]),
        ],
      attendances,
      now: _on22nd,
    );

    expect(_row(_day20), findsOneWidget);
    expect(_markButton(_day20), findsNothing);
    expect(_markButton(_day21), findsOneWidget);
    expect(_markButton(_day22), findsOneWidget);
    expect(attendances.calls, 0);
  });

  // REQ-024: the list is outdated and the server answers that the day already has an attendance: message and reload
  testWidgets('should show the already marked message and reload when the server refuses', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_campaign()];
    final attendances = FakeMemberAttendanceRepository()
      ..result = const Result<AttendanceMarkError?>.success(AttendanceMarkError.alreadyMarked);
    await _pumpPage(tester, activities, attendances, now: _on22nd);

    // What the server has: the attendance the outdated list did not show.
    activities.activities = [
      _campaign(attendances: [_attendance(_day21, AttendanceStatus.approved)]),
    ];
    await tester.tap(_markButton(_day21));
    await tester.pumpAndSettle();

    expect(attendances.marked, [(activityId: 'a2', day: _day21)]);
    expect(find.descendant(of: find.byType(SnackBar), matching: find.text(_alreadyMarkedMessage)), findsOneWidget);
    expect(activities.calls, 2);
    expect(_markButton(_day21), findsNothing);
    expect(_markButton(_day20), findsOneWidget);
    expect(_markButton(_day22), findsOneWidget);
  });
}
