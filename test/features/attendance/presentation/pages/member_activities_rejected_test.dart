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

const _rejectedMessage = 'Sua presença foi recusada. Fale com a diretoria.';
const _markLabel = 'Marcar presença';

final _august5th = DateTime(2026, 8, 5);
final _day20 = DateTime(2026, 12, 20);
final _day21 = DateTime(2026, 12, 21);
final _day22 = DateTime(2026, 12, 22);

// Noon on the São Paulo clock (UTC-3).
final _onAugust12th = DateTime.utc(2026, 8, 12, 15);
final _on21st = DateTime.utc(2026, 12, 21, 15);

MemberActivity _meeting({List<Attendance> attendances = const []}) => MemberActivity(
  activity: Activity(
    id: 'a1',
    clubId: '',
    activityTypeId: '',
    typeName: 'Reunião',
    name: 'Reunião de 5 de agosto',
    startDate: _august5th,
    points: 10,
  ),
  attendances: attendances,
);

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

Attendance _rejected(String activityId, DateTime day) => Attendance(
  id: 'att-$activityId-${day.day}',
  activityId: activityId,
  memberId: 'mem-1',
  day: day,
  status: AttendanceStatus.rejected,
);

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

Finder _row(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.day(activityId, day));

Finder _markButton(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.markButton(activityId, day));

Finder _notice(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.rejectedNotice(activityId, day));

void _expectNoticeInRow(String activityId, DateTime day) {
  expect(find.descendant(of: _row(activityId, day), matching: _notice(activityId, day)), findsOneWidget);
  expect(find.descendant(of: _notice(activityId, day), matching: find.text(_rejectedMessage)), findsOneWidget);
}

void main() {
  // REQ-025: João's 08/05 attendance was rejected on 08/10, he tries to mark it on 08/12: 0 new attendances,
  // 1 rejection notice
  testWidgets('should show the rejected notice and no button on the rejected day', (tester) async {
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()
        ..activities = [
          _meeting(attendances: [_rejected('a1', _august5th)]),
        ],
      attendances,
      now: _onAugust12th,
    );

    _expectNoticeInRow('a1', _august5th);
    expect(find.text(_rejectedMessage), findsOneWidget);
    expect(_markButton('a1', _august5th), findsNothing);
    expect(find.text(_markLabel), findsNothing);
    expect(attendances.calls, 0);
  });

  // REQ-025: the list is outdated and the server answers that the attendance was rejected: message and reload
  testWidgets('should show the rejected notice and reload when the server refuses', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_meeting()];
    final attendances = FakeMemberAttendanceRepository()
      ..result = const Result<AttendanceMarkError?>.success(AttendanceMarkError.rejected);
    await _pumpPage(tester, activities, attendances, now: _onAugust12th);

    // What the server has: the rejected attendance the outdated list did not show.
    activities.activities = [
      _meeting(attendances: [_rejected('a1', _august5th)]),
    ];
    await tester.tap(_markButton('a1', _august5th));
    await tester.pumpAndSettle();

    expect(attendances.marked, [(activityId: 'a1', day: _august5th)]);
    expect(find.descendant(of: find.byType(SnackBar), matching: find.text(_rejectedMessage)), findsOneWidget);
    expect(activities.calls, 2);
    _expectNoticeInRow('a1', _august5th);
    expect(_markButton('a1', _august5th), findsNothing);
  });

  // REQ-025: campaign from 12/20 to 12/22 rejected on the 20th, on 12/21 João may still mark the 21st
  testWidgets('should keep the other days open when one day was rejected', (tester) async {
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()
        ..activities = [
          _campaign(attendances: [_rejected('a2', _day20)]),
        ],
      attendances,
      now: _on21st,
    );

    _expectNoticeInRow('a2', _day20);
    expect(_markButton('a2', _day20), findsNothing);
    expect(_markButton('a2', _day21), findsOneWidget);
    expect(_notice('a2', _day21), findsNothing);
    expect(_notice('a2', _day22), findsNothing);
    expect(find.text(_rejectedMessage), findsOneWidget);

    await tester.tap(_markButton('a2', _day21));
    await tester.pumpAndSettle();

    expect(attendances.marked, [(activityId: 'a2', day: _day21)]);
  });

  // REQ-025: with reduced motion the rejection notice shows up without a hanging animation
  testWidgets('should show the rejected notice with reduced motion', (tester) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);

    await _pumpPage(
      tester,
      FakeMemberActivityRepository()
        ..activities = [
          _meeting(attendances: [_rejected('a1', _august5th)]),
        ],
      FakeMemberAttendanceRepository(),
      now: _onAugust12th,
    );

    _expectNoticeInRow('a1', _august5th);
    expect(tester.takeException(), isNull);
  });
}
