import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activity_poll/presentation/widgets/poll_status_banner.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/member_activities_page.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/member_poll_fixtures.dart';
import '../../../../helpers/pump_app.dart';

const _notAnswered = 'Falta responder a enquete';
const _answered = 'Enquete respondida';
const _closed = 'Enquete encerrada';
const _deadline = 'Responda até 19/12 às 18h00';

/// One minute after the deadline of the dinner poll.
final _afterDeadline = dinnerDeadline.add(const Duration(minutes: 1));

Future<void> _pumpPage(WidgetTester tester, MemberActivity item, DateTime now) async {
  await pumpApp(
    tester,
    const MemberActivitiesPage(),
    container: memberPollContainer(FakeMemberActivityRepository()..activities = [item], now: now),
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
}

Finder _banner() => find.byKey(MemberActivitiesKeys.answerPollButton('a-dinner'));

Finder _inBanner(String text) => find.descendant(of: _banner(), matching: find.text(text));

void main() {
  // REQ-052 C1: dinner of 20/12 with a poll and deadline 19/12 at 18h00 registered on 01/12: on 02/12, 1 activity with
  // "Falta responder a enquete" and "Responda até 19/12 às 18h00"
  testWidgets('should show the poll banner instead of the answer button before the activity day', (tester) async {
    await _pumpPage(tester, dinnerWithPoll, pollNow);

    expect(find.byKey(MemberActivitiesKeys.tile('a-dinner')), findsOneWidget);
    expect(tester.widget(_banner()), isA<PollStatusBanner>());
    expect(find.byType(PollStatusBanner), findsOneWidget);
    expect(_inBanner(_notAnswered), findsOneWidget);
    expect(_inBanner(_deadline), findsOneWidget);
    expect(find.text(_deadline), findsOneWidget);
    expect(find.text('Responder'), findsNothing);
  });

  // REQ-052 C2: on 02/12, João tries to mark attendance at the dinner of 20/12: 0 attendances
  testWidgets('should offer no attendance button next to the poll banner', (tester) async {
    final attendances = FakeMemberAttendanceRepository();
    await pumpApp(
      tester,
      const MemberActivitiesPage(),
      container: memberPollContainer(
        FakeMemberActivityRepository()..activities = [dinnerWithPoll],
        attendances: attendances,
      ),
      reduceMotion: true,
    );
    await tester.pumpAndSettle();

    expect(find.byType(PollStatusBanner), findsOneWidget);
    expect(find.byKey(MemberActivitiesKeys.markButton('a-dinner', dinnerDay)), findsNothing);
    expect(find.text('Marcar presença'), findsNothing);
    expect(attendances.calls, 0);
  });

  // REQ-052 C3: meeting of 20/12 without a poll registered on 01/12: on 02/12, 0 activities of 20/12 to mark
  testWidgets('should show no poll banner without poll', (tester) async {
    // The database already leaves it out of the list; here it comes without a poll.
    await _pumpPage(tester, meetingWithoutPoll, pollNow);

    expect(find.byKey(MemberActivitiesKeys.tile('a-meeting')), findsOneWidget);
    expect(find.byType(PollStatusBanner), findsNothing);
    expect(find.text(_notAnswered), findsNothing);
    expect(find.textContaining('Responda até'), findsNothing);
  });

  // REQ-052: the member of a Rondônia club sees the same deadline instant as 19/12 at 17h00
  testWidgets('should show the banner deadline on the member club clock', (tester) async {
    await pumpApp(
      tester,
      const MemberActivitiesPage(),
      container: memberPollContainer(
        FakeMemberActivityRepository()..activities = [dinnerWithPoll],
        timeZone: ClubTimeZone.portoVelho,
      ),
      reduceMotion: true,
    );
    await tester.pumpAndSettle();

    expect(_inBanner('Responda até 19/12 às 17h00'), findsOneWidget);
  });

  // REQ-090: one minute before the deadline of 19/12 at 18h00, without answer: the card still asks for it
  testWidgets('should ask for the answer one minute before the deadline', (tester) async {
    await _pumpPage(tester, dinnerWithPoll, ClubTimeZone.saoPaulo.instantOf(DateTime(2026, 12, 19, 17, 59)));

    expect(_inBanner(_notAnswered), findsOneWidget);
    expect(_inBanner(_deadline), findsOneWidget);
    expect(find.text(_closed), findsNothing);
  });

  // REQ-090: at 18h00 of 19/12, without answer: the card shows the poll closed, without the deadline
  testWidgets('should show the closed banner at the deadline', (tester) async {
    await _pumpPage(tester, dinnerWithPoll, dinnerDeadline);

    expect(_inBanner(_closed), findsOneWidget);
    expect(find.text(_notAnswered), findsNothing);
    expect(find.text(_deadline), findsNothing);
  });

  // REQ-090: answered poll at 18h01 of 19/12: the card shows it answered, not closed
  testWidgets('should show the answered banner after the deadline', (tester) async {
    await _pumpPage(tester, answeredDinnerWithPoll, _afterDeadline);

    expect(_inBanner(_answered), findsOneWidget);
    expect(find.text(_closed), findsNothing);
    expect(find.text(_notAnswered), findsNothing);
    expect(find.text(_deadline), findsNothing);
  });

  // REQ-090: answered poll on 02/12, before the deadline: the card shows it answered
  testWidgets('should show the answered banner before the deadline', (tester) async {
    await _pumpPage(tester, answeredDinnerWithPoll, pollNow);

    expect(_inBanner(_answered), findsOneWidget);
    expect(find.text(_notAnswered), findsNothing);
    expect(find.text(_deadline), findsNothing);
  });

  // REQ-052: the banner of a closed poll still opens it
  testWidgets('should open the poll when tapping the closed banner', (tester) async {
    await pumpAppWithRouter(
      tester,
      const MemberActivitiesPage(),
      container: memberPollContainer(
        FakeMemberActivityRepository()..activities = [dinnerWithPoll],
        now: _afterDeadline,
      ),
      destinations: [Routes.memberActivityPoll],
      reduceMotion: true,
    );
    await tester.pumpAndSettle();

    await tester.tap(_banner());
    await tester.pumpAndSettle();

    expect(find.text('destino: /associado/eventos/a-dinner/enquete'), findsOneWidget);
  });
}
