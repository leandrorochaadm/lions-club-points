import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/presentation/pages/member_activities_page.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_poll_fixtures.dart';
import '../../../../helpers/pump_app.dart';

/// The dinner of 20/12, canceled on 15/12.
final _canceledDinner = MemberActivity(
  activity: dinnerWithPoll.activity.copyWith(canceledAt: DateTime.utc(2026, 12, 15, 13)),
  poll: dinnerPoll,
);

/// 10h00 of 16/12/2026 on the São Paulo clock.
final _dec16 = ClubTimeZone.saoPaulo.instantOf(DateTime(2026, 12, 16, 10));

Future<void> _pumpPage(WidgetTester tester, List<MemberActivity> items) async {
  await pumpApp(
    tester,
    const MemberActivitiesPage(),
    container: memberPollContainer(FakeMemberActivityRepository()..activities = items, now: _dec16),
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
}

void main() {
  // REQ-066: the dinner of 20/12, canceled on 15/12, on 16/12: the list marks it "Cancelado", without deadline nor
  // "Responder"
  testWidgets('should mark the canceled activity with poll and offer no answer', (tester) async {
    await _pumpPage(tester, [_canceledDinner]);

    expect(find.byKey(MemberActivitiesKeys.tile('a-dinner')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(MemberActivitiesKeys.canceledBadge('a-dinner')),
        matching: find.text('Cancelado'),
        matchRoot: true,
      ),
      findsOneWidget,
    );
    expect(find.byKey(MemberActivitiesKeys.pollDeadline('a-dinner')), findsNothing);
    expect(find.byKey(MemberActivitiesKeys.answerPollButton('a-dinner')), findsNothing);
    expect(find.textContaining('Responda até'), findsNothing);
    expect(find.text('Responder'), findsNothing);
  });

  // REQ-066: next to the canceled dinner, an activity with poll that was not canceled keeps its "Responder" and has
  // no "Cancelado" mark
  testWidgets('should keep the answer button of an activity that was not canceled', (tester) async {
    await _pumpPage(tester, [_canceledDinner, campaignWithPoll]);

    expect(find.byKey(MemberActivitiesKeys.answerPollButton('a-campaign')), findsOneWidget);
    expect(find.byKey(MemberActivitiesKeys.canceledBadge('a-campaign')), findsNothing);
    expect(find.byKey(MemberActivitiesKeys.answerPollButton('a-dinner')), findsNothing);
  });
}
