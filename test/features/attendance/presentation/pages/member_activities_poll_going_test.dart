import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/member_activities_page.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/member_poll_fixtures.dart';
import '../../../../helpers/poll_response_fakes.dart' show FakePollResponseRepository;
import '../../../../helpers/pump_app.dart';

const _markLabel = 'Marcar presença';
const _pendingLabel = 'pendente';

/// 10h00 of 20/12/2026, the dinner day, on the São Paulo clock.
final _onDinnerDay = ClubTimeZone.saoPaulo.instantOf(DateTime(2026, 12, 20, 10));

/// João's saved answer: "Vou" on the dinner day.
final _goingResponse = PollResponse(memberId: 'mem-1', choices: {dinnerDay: PollChoice.going}, guestCount: 0);

MemberActivity _dinner({AttendanceStatus? status}) => MemberActivity(
  activity: dinnerWithPoll.activity,
  poll: dinnerWithPoll.poll,
  attendances: [
    if (status != null)
      Attendance(id: 'att-dinner', activityId: 'a-dinner', memberId: 'mem-1', day: dinnerDay, status: status),
  ],
);

Future<void> _pumpPage(
  WidgetTester tester,
  FakeMemberActivityRepository activities,
  FakeMemberAttendanceRepository attendances,
) async {
  await pumpApp(
    tester,
    const MemberActivitiesPage(),
    container: memberPollContainer(
      activities,
      attendances: attendances,
      now: _onDinnerDay,
      responses: FakePollResponseRepository()..mineResult = Result.success(_goingResponse),
    ),
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
}

Finder _markButton() => find.byKey(MemberActivitiesKeys.markButton('a-dinner', dinnerDay));

Finder _status() => find.byKey(MemberActivitiesKeys.status('a-dinner', dinnerDay));

void main() {
  // REQ-065: João answered "Vou" and marks attendance on 20/12: 1 pending attendance
  testWidgets('should offer the attendance button on the day and mark 1 pending attendance after answering going', (
    tester,
  ) async {
    final activities = FakeMemberActivityRepository()..activities = [_dinner()];
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(tester, activities, attendances);

    expect(_markButton(), findsOneWidget);
    expect(find.descendant(of: _markButton(), matching: find.text(_markLabel)), findsOneWidget);
    expect(attendances.calls, 0);

    // What the server answers once the attendance is saved.
    activities.activities = [_dinner(status: AttendanceStatus.pending)];
    await tester.tap(_markButton());
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.calls, 1);
    expect(attendances.marked, [(activityId: 'a-dinner', day: dinnerDay)]);
    expect(find.descendant(of: _status(), matching: find.text(_pendingLabel)), findsOneWidget);
    expect(_markButton(), findsNothing);
  });

  // REQ-065: Pedro answered "Vou" and neither went nor marked attendance: 0 attendances, 0 points
  testWidgets('should show no attendance while the member only answered going', (tester) async {
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [_dinner()], attendances);

    expect(_markButton(), findsOneWidget);
    expect(find.descendant(of: _status(), matching: find.text(_pendingLabel)), findsNothing);
    expect(find.text(_pendingLabel), findsNothing);
    expect(attendances.calls, 0);
    expect(attendances.marked, isEmpty);
  });
}
