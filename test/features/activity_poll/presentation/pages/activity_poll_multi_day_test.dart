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

const _choiceMissingMessage = 'Escolha se você vai.';
const _closedMessage = 'Enquete encerrada.';
const _guestCountLabel = 'Pessoas que leva junto';
const _sentMessage = 'Resposta enviada. Você pode mudar até 18/12 às 20h00.';

final _day20 = campaignDays[0];
final _day21 = campaignDays[1];
final _day22 = campaignDays[2];

final _goingOn21 = {_day20: PollChoice.notGoing, _day21: PollChoice.going, _day22: PollChoice.notGoing};

final _form = find.byKey(ActivityPollAnswerKeys.form);
final _guestCount = find.byKey(ActivityPollAnswerKeys.guestCount);
final _sendButton = find.byKey(ActivityPollAnswerKeys.sendButton);
final _choiceError = find.byKey(ActivityPollAnswerKeys.choiceError);
final _closed = find.byKey(ActivityPollAnswerKeys.closed);

Finder _choice(DateTime day, PollChoice choice) => find.byKey(ActivityPollAnswerKeys.choice(day, choice.apiValue));

/// The key may sit on the widget itself or on a widget around it.
Finder _within(Finder of, Finder matching) => find.descendant(of: of, matching: matching, matchRoot: true);

bool _isSelected(WidgetTester tester, DateTime day, PollChoice choice) => tester
    .widget<SegmentedButton<PollChoice>>(
      find.ancestor(of: _choice(day, choice), matching: find.byType(SegmentedButton<PollChoice>)),
    )
    .selected
    .contains(choice);

String _guestCountText(WidgetTester tester) =>
    tester.widget<EditableText>(_within(_guestCount, find.byType(EditableText))).controller.text;

Future<void> _pumpPage(WidgetTester tester, {FakePollResponseRepository? responses, DateTime? now}) async {
  await pumpApp(
    tester,
    const ActivityPollAnswerPage(activityId: 'a-campaign'),
    container: memberPollContainer(
      FakeMemberActivityRepository()..activities = [campaignWithPoll],
      responses: responses,
      now: now,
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

Future<void> _typeGuestCount(WidgetTester tester, String text) async {
  await tester.enterText(_within(_guestCount, find.byType(EditableText)), text);
  await tester.pumpAndSettle();
}

void _expectSent(FakePollResponseRepository responses, Map<DateTime, PollChoice> choices, int guestCount) {
  expect(responses.answered, hasLength(1));
  expect(responses.answered.single.activityId, 'a-campaign');
  expect(responses.answered.single.choices, choices);
  expect(responses.answered.single.guestCount, guestCount);
}

void _expectConfirmation() => expect(inToast(find.text(_sentMessage)), findsOneWidget);

void main() {
  // REQ-064: the campaign is opened before the deadline: "Vou" or "Não vou" for each day, each with its date
  testWidgets('should show one choice per day with its date', (tester) async {
    await _pumpPage(tester);

    for (final (day, label) in [(_day20, '20/12'), (_day21, '21/12'), (_day22, '22/12')]) {
      expect(_within(find.byKey(ActivityPollAnswerKeys.day(day)), find.text(label)), findsOneWidget);
      expect(_within(_choice(day, PollChoice.going), find.text('Vou')), findsOneWidget);
      expect(_within(_choice(day, PollChoice.notGoing), find.text('Não vou')), findsOneWidget);
    }
    expect(_within(_form, find.byType(SegmentedButton<PollChoice>)), findsNWidgets(3));
    expect(_guestCount, findsNothing);
  });

  // REQ-064: "Vou" on the 21st and on the 22nd: a single number of guests for the whole campaign
  testWidgets('should show a single guest count for the whole campaign', (tester) async {
    await _pumpPage(tester);

    await _tap(tester, _choice(_day21, PollChoice.going));
    await _tap(tester, _choice(_day22, PollChoice.going));

    expect(_guestCount, findsOneWidget);
    expect(find.text(_guestCountLabel), findsOneWidget);
  });

  // REQ-064: campaign from 12/20 to 12/22, João marks "Vou" on the 21st, "Não vou" on the 20th and 22nd, and takes 2:
  // 1 answer with 3 days and 2 guests
  testWidgets('should send 1 answer with 3 days and 2 guests', (tester) async {
    final responses = FakePollResponseRepository();
    await _pumpPage(tester, responses: responses);

    await _tap(tester, _choice(_day20, PollChoice.notGoing));
    await _tap(tester, _choice(_day21, PollChoice.going));
    await _tap(tester, _choice(_day22, PollChoice.notGoing));
    await _typeGuestCount(tester, '2');
    await _tap(tester, _sendButton);

    _expectSent(responses, _goingOn21, 2);
    _expectConfirmation();
  });

  // REQ-064: João marks the 20th and the 21st and sends without the 22nd: 0 answers saved, "Escolha se você vai."
  testWidgets('should ask the missing day before sending', (tester) async {
    final responses = FakePollResponseRepository();
    await _pumpPage(tester, responses: responses);

    await _tap(tester, _choice(_day20, PollChoice.notGoing));
    await _tap(tester, _choice(_day21, PollChoice.going));
    await _typeGuestCount(tester, '2');
    await _tap(tester, _sendButton);

    expect(responses.answered, isEmpty);
    expect(_within(_choiceError, find.text(_choiceMissingMessage)), findsOneWidget);
  });

  // REQ-064: deadline 12/18 at 20h00, João changes the 22nd at 19h59 of 12/18: 1 answer changed
  testWidgets('should change day 22 before the deadline', (tester) async {
    final responses = FakePollResponseRepository()
      ..mineResult = Result<PollResponse?>.success(PollResponse(memberId: 'mem-1', choices: _goingOn21, guestCount: 2));
    await _pumpPage(tester, responses: responses, now: ClubTimeZone.saoPaulo.instantOf(DateTime(2026, 12, 18, 19, 59)));

    for (final MapEntry(key: day, value: choice) in _goingOn21.entries) {
      expect(_isSelected(tester, day, choice), isTrue);
    }
    expect(_guestCountText(tester), '2');

    await _tap(tester, _choice(_day22, PollChoice.going));
    await _tap(tester, _sendButton);

    _expectSent(responses, {..._goingOn21, _day22: PollChoice.going}, 2);
    _expectConfirmation();
  });

  // REQ-064: deadline 12/18 at 20h00, João tries to change the 22nd at 20h00 of 12/18: 0 changes, the 3 days closed
  testWidgets('should close the 3 days together at the deadline', (tester) async {
    final responses = FakePollResponseRepository();
    await _pumpPage(tester, responses: responses, now: ClubTimeZone.saoPaulo.instantOf(DateTime(2026, 12, 18, 20)));

    expect(_within(_closed, find.text(_closedMessage)), findsOneWidget);
    for (final day in campaignDays) {
      for (final choice in PollChoice.values) {
        expect(_choice(day, choice), findsNothing);
      }
    }
    expect(_sendButton, findsNothing);
    expect(_guestCount, findsNothing);
    expect(responses.answered, isEmpty);
  });

  // REQ-062: single day dinner (REQ-064 only asks the day of activities longer than one day): no date above the choices
  testWidgets('should not show the day date for a one day activity', (tester) async {
    await pumpApp(
      tester,
      const ActivityPollAnswerPage(activityId: 'a-dinner'),
      container: memberPollContainer(FakeMemberActivityRepository()..activities = [dinnerWithPoll]),
    );
    await tester.pumpAndSettle();

    expect(_choice(dinnerDay, PollChoice.going), findsOneWidget);
    expect(_choice(dinnerDay, PollChoice.notGoing), findsOneWidget);
    expect(find.byKey(ActivityPollAnswerKeys.day(dinnerDay)), findsNothing);
  });
}
