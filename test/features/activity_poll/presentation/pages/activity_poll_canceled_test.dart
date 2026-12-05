import 'package:flutter/widgets.dart' show Key;
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/presentation/pages/activity_poll_answer_page.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_poll_fixtures.dart';
import '../../../../helpers/poll_response_fakes.dart' show FakePollResponseRepository;
import '../../../../helpers/pump_app.dart';

const _canceledMessage = 'Este evento foi cancelado.';

/// The dinner of 20/12, canceled on 15/12.
final _canceledDinner = MemberActivity(
  activity: dinnerWithPoll.activity.copyWith(canceledAt: DateTime.utc(2026, 12, 15, 13)),
  poll: dinnerPoll,
);

/// 10h00 of 16/12/2026 on the São Paulo clock.
final _dec16 = ClubTimeZone.saoPaulo.instantOf(DateTime(2026, 12, 16, 10));

/// The key may sit on the widget itself or on a widget around it.
Finder _within(Key key, Finder matching) => find.descendant(of: find.byKey(key), matching: matching, matchRoot: true);

Future<FakePollResponseRepository> _pumpCanceled(WidgetTester tester, DateTime now) async {
  final responses = FakePollResponseRepository()
    ..mineResult = Result<PollResponse?>.success(
      PollResponse(memberId: 'mem-1', choices: {dinnerDay: PollChoice.going}, guestCount: 0),
    );
  await pumpApp(
    tester,
    const ActivityPollAnswerPage(activityId: 'a-dinner'),
    container: memberPollContainer(
      FakeMemberActivityRepository()..activities = [_canceledDinner],
      responses: responses,
      now: now,
    ),
  );
  await tester.pumpAndSettle();
  return responses;
}

void _expectCanceled(FakePollResponseRepository responses) {
  expect(
    _within(ActivityPollAnswerKeys.activityName, find.text('Jantar de confraternização — Cancelado')),
    findsOneWidget,
  );
  expect(_within(ActivityPollAnswerKeys.canceled, find.text(_canceledMessage)), findsOneWidget);
  expect(find.byKey(ActivityPollAnswerKeys.form), findsNothing);
  expect(find.byKey(ActivityPollAnswerKeys.sendButton), findsNothing);
  expect(find.text('Enviar resposta'), findsNothing);
  expect(find.byKey(ActivityPollAnswerKeys.deadline), findsNothing);
  expect(find.byKey(ActivityPollAnswerKeys.notFound), findsNothing);
  expect(responses.answered, isEmpty);
}

void main() {
  // REQ-066: João answered "Vou" for the dinner of 20/12, canceled on 15/12, and opens it on 16/12:
  // "Jantar de confraternização — Cancelado", 0 answers accepted
  testWidgets('should show the canceled activity without the answer form', (tester) async {
    final responses = await _pumpCanceled(tester, _dec16);

    _expectCanceled(responses);
    expect(find.byKey(ActivityPollAnswerKeys.closed), findsNothing);
  });

  // REQ-066: the canceled dinner keeps "Este evento foi cancelado." after the poll deadline, up to the end of its
  // first day, instead of "Enquete encerrada."
  testWidgets('should show the canceled notice instead of the closed poll after the deadline', (tester) async {
    final responses = await _pumpCanceled(tester, ClubTimeZone.saoPaulo.instantOf(DateTime(2026, 12, 20, 20)));

    _expectCanceled(responses);
    expect(find.text('Enquete encerrada.'), findsNothing);
  });
}
