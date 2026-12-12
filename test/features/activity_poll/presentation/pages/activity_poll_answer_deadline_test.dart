import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/presentation/pages/activity_poll_answer_page.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';

import '../../../../helpers/feedback_finders.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_poll_fixtures.dart';
import '../../../../helpers/poll_response_fakes.dart' show FakePollResponseRepository;
import '../../../../helpers/pump_app.dart';

const _closedMessage = 'Enquete encerrada.';

final _form = find.byKey(ActivityPollAnswerKeys.form);
final _deadline = find.byKey(ActivityPollAnswerKeys.deadline);
final _closed = find.byKey(ActivityPollAnswerKeys.closed);
final _sendButton = find.byKey(ActivityPollAnswerKeys.sendButton);
final _guestCount = find.byKey(ActivityPollAnswerKeys.guestCount);

Finder _choice(PollChoice choice) => find.byKey(ActivityPollAnswerKeys.choice(dinnerDay, choice.apiValue));

/// The key may sit on the widget itself or on a widget around it.
Finder _within(Finder of, Finder matching) => find.descendant(of: of, matching: matching, matchRoot: true);

Future<void> _pumpPage(
  WidgetTester tester, {
  FakePollResponseRepository? responses,
  DateTime? now,
  ClubTimeZone timeZone = ClubTimeZone.saoPaulo,
}) async {
  await pumpApp(
    tester,
    const ActivityPollAnswerPage(activityId: 'a-dinner'),
    container: memberPollContainer(
      FakeMemberActivityRepository()..activities = [dinnerWithPoll],
      responses: responses,
      now: now,
      timeZone: timeZone,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _sendGoingWithTwo(WidgetTester tester) async {
  await _tap(tester, _choice(PollChoice.going));
  await tester.enterText(_within(_guestCount, find.byType(EditableText)), '2');
  await tester.pumpAndSettle();
  await _tap(tester, _sendButton);
}

Future<void> _expectClosedAt(WidgetTester tester, DateTime now) async {
  final responses = FakePollResponseRepository();
  await _pumpPage(tester, responses: responses, now: now);

  expect(_within(_closed, find.text(_closedMessage)), findsOneWidget);
  expect(_form, findsNothing);
  expect(_sendButton, findsNothing);
  expect(_deadline, findsNothing);
  expect(responses.lookedUp, isEmpty);
  expect(responses.answered, isEmpty);
}

void main() {
  // REQ-063: João answered "Vou, levo 2" and changes to "Não vou" before the deadline: 1 answer, "Não vou"
  testWidgets('should send the changed answer when the saved one is going', (tester) async {
    final responses = FakePollResponseRepository()
      ..mineResult = Result<PollResponse?>.success(
        PollResponse(memberId: 'mem-1', choices: {dinnerDay: PollChoice.going}, guestCount: 2),
      );
    await _pumpPage(tester, responses: responses);

    await _tap(tester, _choice(PollChoice.notGoing));
    await _tap(tester, _sendButton);

    expect(responses.answered, hasLength(1));
    expect(responses.answered.single.choices, {dinnerDay: PollChoice.notGoing});
    expect(responses.answered.single.guestCount, 0);
  });

  // REQ-063: deadline 12/19 at 18h00, João answers at 17h59: 1 answer accepted
  testWidgets('should show the form one minute before the deadline', (tester) async {
    final responses = FakePollResponseRepository();
    await _pumpPage(tester, responses: responses, now: dinnerDeadline.subtract(const Duration(minutes: 1)));

    expect(_form, findsOneWidget);
    expect(_within(_deadline, find.text('Responda até 19/12 às 18h00')), findsOneWidget);
    expect(_closed, findsNothing);

    await _sendGoingWithTwo(tester);

    expect(responses.answered, hasLength(1));
  });

  // REQ-063: deadline 12/19 at 18h00, João answers at 18h00: 0 answers accepted, "Enquete encerrada."
  testWidgets('should show the poll closed at the deadline', (tester) => _expectClosedAt(tester, dinnerDeadline));

  // REQ-063: deadline 12/19 at 18h00, João answers at 18h01: 0 answers accepted, "Enquete encerrada."
  testWidgets(
    'should show the poll closed after the deadline',
    (tester) => _expectClosedAt(tester, dinnerDeadline.add(const Duration(minutes: 1))),
  );

  // REQ-063: answer sent with deadline 12/19 at 18h00: "Resposta enviada. Você pode mudar até 19/12 às 18h00."
  testWidgets('should confirm the answer with the deadline', (tester) async {
    await _pumpPage(tester);

    await _sendGoingWithTwo(tester);

    expect(
      inToast(find.text('Resposta enviada. Você pode mudar até 19/12 às 18h00.')),
      findsOneWidget,
    );
  });

  // REQ-063: member in Rondônia, same deadline instant: the confirmation shows it on the club clock, 17h00
  testWidgets('should confirm the answer with the deadline on the club clock', (tester) async {
    await _pumpPage(tester, timeZone: ClubTimeZone.portoVelho);

    await _sendGoingWithTwo(tester);

    expect(
      inToast(find.text('Resposta enviada. Você pode mudar até 19/12 às 17h00.')),
      findsOneWidget,
    );
  });

  // REQ-063: with reduced motion, "Enquete encerrada." shows without animations
  testWidgets('should show the closed poll with animations disabled', (tester) async {
    await pumpApp(
      tester,
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: const ActivityPollAnswerPage(activityId: 'a-dinner'),
        ),
      ),
      container: memberPollContainer(
        FakeMemberActivityRepository()..activities = [dinnerWithPoll],
        now: dinnerDeadline,
      ),
    );
    // One frame delivers the activity list and the next one the club time zone: nothing may still be moving.
    await tester.pump();
    await tester.pump();

    expect(_within(_closed, find.text(_closedMessage)), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
