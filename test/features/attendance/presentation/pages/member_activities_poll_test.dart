import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/member_activities_page.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/member_poll_fixtures.dart';
import '../../../../helpers/pump_app.dart';

Future<void> _pumpPage(
  WidgetTester tester,
  FakeMemberActivityRepository activities, {
  FakeMemberAttendanceRepository? attendances,
  ClubTimeZone timeZone = ClubTimeZone.saoPaulo,
}) async {
  await pumpApp(
    tester,
    const MemberActivitiesPage(),
    container: memberPollContainer(activities, attendances: attendances, timeZone: timeZone),
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
}

Finder _deadline(String activityId) => find.byKey(MemberActivitiesKeys.pollDeadline(activityId));

Finder _answerButton(String activityId) => find.byKey(MemberActivitiesKeys.answerPollButton(activityId));

/// The deadline is a line of the poll banner, which carries the key that opens the poll.
Finder _deadlineText(String activityId, String text) =>
    find.descendant(of: _answerButton(activityId), matching: find.text(text));

void main() {
  // REQ-052 C1: dinner of 20/12 with a poll and deadline 19/12 at 18h00 registered on 01/12: on 02/12, 1 activity with
  // "Falta responder a enquete" and "Responda até 19/12 às 18h00"
  testWidgets('should show the poll deadline and the poll banner before the activity day', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [dinnerWithPoll]);

    expect(find.byKey(MemberActivitiesKeys.tile('a-dinner')), findsOneWidget);
    expect(_deadlineText('a-dinner', 'Responda até 19/12 às 18h00'), findsOneWidget);
    expect(find.text('Responda até 19/12 às 18h00'), findsOneWidget);
    expect(_answerButton('a-dinner'), findsOneWidget);
    expect(
      find.descendant(of: _answerButton('a-dinner'), matching: find.text('Falta responder a enquete')),
      findsOneWidget,
    );
  });

  // REQ-052: on 02/12, João tries to mark attendance at the dinner of 20/12: 0 attendances
  testWidgets('should offer no attendance button before the day of an activity with poll', (tester) async {
    final attendances = FakeMemberAttendanceRepository();
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [dinnerWithPoll], attendances: attendances);

    expect(find.byKey(MemberActivitiesKeys.tile('a-dinner')), findsOneWidget);
    expect(find.byKey(MemberActivitiesKeys.markButton('a-dinner', dinnerDay)), findsNothing);
    expect(find.text('Marcar presença'), findsNothing);
    expect(attendances.calls, 0);
  });

  // REQ-052: meeting of 20/12 without a poll registered on 01/12: on 02/12, nothing of a poll is offered for it
  testWidgets('should show neither deadline nor answer button without poll', (tester) async {
    // The database already leaves it out of the list; here it comes without a poll.
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [meetingWithoutPoll]);

    expect(find.byKey(MemberActivitiesKeys.tile('a-meeting')), findsOneWidget);
    expect(_deadline('a-meeting'), findsNothing);
    expect(_answerButton('a-meeting'), findsNothing);
    expect(find.textContaining('Responda até'), findsNothing);
    expect(find.text('Responder'), findsNothing);
  });

  // REQ-052: the member of a Rondônia club sees the same deadline instant as 19/12 at 17h00
  testWidgets('should show the deadline on the member club clock', (tester) async {
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [dinnerWithPoll],
      timeZone: ClubTimeZone.portoVelho,
    );

    expect(_deadlineText('a-dinner', 'Responda até 19/12 às 17h00'), findsOneWidget);
  });

  // REQ-052: tapping the poll banner of the dinner opens its poll
  // REQ-061: João did not see the link and opens the activity in the list: the poll of the dinner of 20/12 opens
  testWidgets('should open the poll when tapping the poll banner', (tester) async {
    await pumpAppWithRouter(
      tester,
      const MemberActivitiesPage(),
      container: memberPollContainer(FakeMemberActivityRepository()..activities = [dinnerWithPoll]),
      destinations: [Routes.memberActivityPoll],
      reduceMotion: true,
    );
    await tester.pumpAndSettle();

    await tester.tap(_answerButton('a-dinner'));
    await tester.pumpAndSettle();

    expect(find.text('destino: /associado/eventos/a-dinner/enquete'), findsOneWidget);
  });
}
