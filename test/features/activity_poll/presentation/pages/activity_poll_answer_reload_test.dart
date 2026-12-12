import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/presentation/pages/activity_poll_answer_page.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';

import '../../../../helpers/feedback_finders.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_poll_fixtures.dart';
import '../../../../helpers/pump_app.dart';

const _sentMessage = 'Resposta enviada. Você pode mudar até 19/12 às 18h00.';

final _form = find.byKey(ActivityPollAnswerKeys.form);
final _guestCount = find.byKey(ActivityPollAnswerKeys.guestCount);
final _sendButton = find.byKey(ActivityPollAnswerKeys.sendButton);

/// The key may sit on the widget itself or on a widget around it.
Finder _within(Finder of, Finder matching) => find.descendant(of: of, matching: matching, matchRoot: true);

Finder get _guestCountField => _within(_guestCount, find.byType(EditableText));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _sendGoingWithTwo(WidgetTester tester) async {
  await _tap(tester, find.byKey(ActivityPollAnswerKeys.choice(dinnerDay, PollChoice.going.apiValue)));
  await tester.enterText(_guestCountField, '2');
  await tester.pumpAndSettle();
  await _tap(tester, _sendButton);
}

void _expectFormAndMessageKept(WidgetTester tester) {
  expect(_form, findsOneWidget);
  expect(find.byKey(AsyncViewKeys.loading), findsNothing);
  expect(tester.widget<EditableText>(_guestCountField).controller.text, '2');
  expect(inToast(find.text(_sentMessage)), findsOneWidget);
}

void main() {
  // REQ-052: after João answers, the list of activities is loaded again, so its banner changes, and the page keeps the
  // form and the sent message meanwhile
  testWidgets('should reload the activities after sending, keeping the form and the message', (tester) async {
    final activities = FakeMemberActivityRepository()..activities = [dinnerWithPoll];
    await pumpApp(
      tester,
      const ActivityPollAnswerPage(activityId: 'a-dinner'),
      container: memberPollContainer(activities),
    );
    await tester.pumpAndSettle();
    final loads = activities.calls;
    final reload = Completer<Result<List<MemberActivity>>>();
    activities.held = reload;

    await _sendGoingWithTwo(tester);

    expect(activities.calls, loads + 1);
    _expectFormAndMessageKept(tester);

    reload.complete(Result.success([answeredDinnerWithPoll]));
    await tester.pumpAndSettle();

    _expectFormAndMessageKept(tester);
  });
}
