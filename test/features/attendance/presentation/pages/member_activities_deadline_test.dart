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
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';

import '../../../../helpers/feedback_finders.dart';
import '../../../../helpers/member_access_fakes.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _markLabel = 'Marcar presença';
const _pendingLabel = 'pendente';
const _emptyMessage = 'Nenhum evento aberto para marcar presença agora.';
const _deadlinePassedMessage = 'O prazo para marcar esta presença acabou. Fale com a diretoria.';

final _meetingDay = DateTime(2026, 8, 5);

/// 23h59 of 04/09 on the Rondônia clock, the last minute of the deadline of the 05/08 meeting.
final _lastMinute = DateTime.utc(2026, 9, 5, 3, 59);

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
          FakeMemberAccessRepository()..mineResult = Result.success(_portoVelhoAccess),
        ),
      ],
    ),
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
}

Finder _markButton(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.markButton(activityId, day));

Finder _status(String activityId, DateTime day) => find.byKey(MemberActivitiesKeys.status(activityId, day));

void main() {
  // REQ-020: meeting of 08/05, João marks at 23h59 of 09/04 on the club clock (Rondônia): 1 pending attendance
  testWidgets('should offer the mark button at 23h59 of the last day on the club clock', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_meeting()];
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(tester, activities, attendances, now: _lastMinute);

    expect(find.text(_markLabel), findsOneWidget);
    activities.activities = [_meeting(status: AttendanceStatus.pending)];
    await tester.tap(_markButton('a1', _meetingDay));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.marked, [(activityId: 'a1', day: _meetingDay)]);
    expect(find.descendant(of: _status('a1', _meetingDay), matching: find.text(_pendingLabel)), findsOneWidget);
  });

  // REQ-020: meeting of 08/05, on 09/05 (31 days later): 0 activities of 08/05 in João's list
  testWidgets('should not list the activity at 0h00 of the day after the deadline', (tester) async {
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [_meeting()],
      attendances,
      now: DateTime.utc(2026, 9, 5, 4),
    );

    expect(find.text(_emptyMessage), findsOneWidget);
    expect(find.byKey(MemberActivitiesKeys.tile('a1')), findsNothing);
    expect(find.text(_markLabel), findsNothing);
    expect(attendances.calls, 0);
  });

  // REQ-020: the server refuses the mark because the deadline has passed: message and reloaded list
  testWidgets('should show the deadline message and reload when the server refuses', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [_meeting()];
    final attendances = FakeMemberAttendanceRepository()
      ..result = const Result<AttendanceMarkError?>.success(AttendanceMarkError.deadlinePassed);
    await _pumpPage(tester, activities, attendances, now: _lastMinute);

    // What the server lists after the deadline.
    activities.activities = [];
    await tester.tap(_markButton('a1', _meetingDay));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(attendances.calls, 1);
    expect(inToast(find.text(_deadlinePassedMessage)), findsOneWidget);
    expect(activities.calls, 2);
    expect(find.byKey(MemberActivitiesKeys.tile('a1')), findsNothing);
    expect(find.text(_pendingLabel), findsNothing);
  });
}
