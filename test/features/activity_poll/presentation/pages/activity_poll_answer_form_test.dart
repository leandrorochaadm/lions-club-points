import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/presentation/pages/activity_poll_answer_page.dart';
import 'package:tekton_core/tekton_core.dart' show ShakeOnError, StaggeredEntrance, SuccessCheck;

import '../../../../helpers/feedback_finders.dart';
import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_poll_fixtures.dart';
import '../../../../helpers/poll_response_fakes.dart' show FakePollResponseRepository;
import '../../../../helpers/pump_app.dart';

const _choiceMissingMessage = 'Escolha se você vai.';
const _guestCountMissingMessage = 'Informe quantas pessoas você leva. Se for sozinho, deixe 0.';
const _notFoundMessage = 'Enquete não encontrada.';
const _closedMessage = 'Enquete encerrada.';
const _deadlineMessage = 'Responda até 19/12 às 18h00';

final _form = find.byKey(ActivityPollAnswerKeys.form);
final _guestCount = find.byKey(ActivityPollAnswerKeys.guestCount);
final _sendButton = find.byKey(ActivityPollAnswerKeys.sendButton);
final _choiceError = find.byKey(ActivityPollAnswerKeys.choiceError);
final _formError = find.byKey(ActivityPollAnswerKeys.formError);

Finder _choice(PollChoice choice) => find.byKey(ActivityPollAnswerKeys.choice(dinnerDay, choice.apiValue));

/// The key may sit on the widget itself or on a widget around it.
Finder _within(Finder of, Finder matching) => find.descendant(of: of, matching: matching, matchRoot: true);

bool _isSelected(WidgetTester tester, PollChoice choice) => tester
    .widget<SegmentedButton<PollChoice>>(
      find.ancestor(of: _choice(choice), matching: find.byType(SegmentedButton<PollChoice>)),
    )
    .selected
    .contains(choice);

String _guestCountText(WidgetTester tester) =>
    tester.widget<EditableText>(_within(_guestCount, find.byType(EditableText))).controller.text;

bool _isSendEnabled(WidgetTester tester) =>
    tester.widget<TextButton>(_within(_sendButton, find.byType(TextButton))).onPressed != null;

Future<void> _pumpPage(WidgetTester tester, FakePollResponseRepository responses) async {
  await pumpApp(
    tester,
    const ActivityPollAnswerPage(activityId: 'a-dinner'),
    container: memberPollContainer(FakeMemberActivityRepository()..activities = [dinnerWithPoll], responses: responses),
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

void _expectSent(FakePollResponseRepository responses, PollChoice choice, int guestCount) {
  expect(responses.answered, hasLength(1));
  expect(responses.answered.single.activityId, 'a-dinner');
  expect(responses.answered.single.choices, {dinnerDay: choice});
  expect(responses.answered.single.guestCount, guestCount);
}

void _expectNoError() {
  expect(_choiceError, findsNothing);
  expect(_formError, findsNothing);
  expect(find.text(_choiceMissingMessage), findsNothing);
  expect(find.text(_guestCountMissingMessage), findsNothing);
}

PollResponse _saved(PollChoice choice, int guestCount) =>
    PollResponse(memberId: 'mem-1', choices: {dinnerDay: choice}, guestCount: guestCount);

Future<void> _answerGoing(WidgetTester tester, int guests) async {
  final responses = FakePollResponseRepository();
  await _pumpPage(tester, responses);

  await _tap(tester, _choice(PollChoice.going));
  await _typeGuestCount(tester, '$guests');
  await _tap(tester, _sendButton);

  _expectSent(responses, PollChoice.going, guests);
  _expectNoError();
  // The success check of the button holds before the form is free again.
  await tester.pump(const Duration(milliseconds: 1300));
  await tester.pumpAndSettle();
  expect(_isSendEnabled(tester), isTrue);
}

/// Counts only the error vibrations, leaving out the one of the button tap.
int Function() _recordErrorVibrations(WidgetTester tester) {
  var vibrations = 0;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == 'HapticFeedback.vibrate' && call.arguments == 'HapticFeedbackType.heavyImpact') vibrations++;
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return () => vibrations;
}

void main() {
  // REQ-062: João answers "going" taking 2: 3 people in the total
  testWidgets('should send going with 2 guests', (tester) => _answerGoing(tester, 2));

  // REQ-062: João answers "going" taking 0: 1 person in the total
  testWidgets('should send going with 0 guests', (tester) => _answerGoing(tester, 0));

  // REQ-062: João answers "going" taking 1: 2 people in the total
  testWidgets('should send going with 1 guest', (tester) => _answerGoing(tester, 1));

  // REQ-062: João answers "going" taking 40: 41 people in the total
  testWidgets('should accept 40 guests', (tester) => _answerGoing(tester, 40));

  // REQ-062: João answers "going" with the number blank: 0 answers saved, warning asking how many people he takes
  testWidgets('should ask the guest count when going without it', (tester) async {
    final responses = FakePollResponseRepository();
    await _pumpPage(tester, responses);

    await _tap(tester, _choice(PollChoice.going));
    await _tap(tester, _sendButton);

    expect(responses.answered, isEmpty);
    expect(_within(_guestCount, find.text(_guestCountMissingMessage)), findsOneWidget);
    expect(_choiceError, findsNothing);
    expect(_formError, findsNothing);
  });

  // REQ-062: João answers "not going": 0 people in the total, 0 numbers asked
  testWidgets('should hide the guest count and send 0 when not going', (tester) async {
    final responses = FakePollResponseRepository();
    await _pumpPage(tester, responses);

    await _tap(tester, _choice(PollChoice.notGoing));
    expect(_guestCount, findsNothing);
    await _tap(tester, _sendButton);

    _expectSent(responses, PollChoice.notGoing, 0);
    expect(_guestCount, findsNothing);
    _expectNoError();
  });

  // REQ-062: João types 3 guests and switches to "not going": the number is not asked and 0 guests are sent
  testWidgets('should send 0 guests after switching to not going', (tester) async {
    final responses = FakePollResponseRepository();
    await _pumpPage(tester, responses);

    await _tap(tester, _choice(PollChoice.going));
    await _typeGuestCount(tester, '3');
    await _tap(tester, _choice(PollChoice.notGoing));
    expect(_guestCount, findsNothing);
    await _tap(tester, _sendButton);

    _expectSent(responses, PollChoice.notGoing, 0);
  });

  // REQ-062: João sends without choosing: 0 answers saved, warning "Escolha se você vai."
  testWidgets('should ask the choice when sending without it', (tester) async {
    final responses = FakePollResponseRepository();
    await _pumpPage(tester, responses);

    await _tap(tester, _sendButton);

    expect(responses.answered, isEmpty);
    expect(_within(_choiceError, find.text(_choiceMissingMessage)), findsOneWidget);
    expect(_formError, findsNothing);
  });

  // REQ-062: the missing choice warning goes away once João chooses
  testWidgets('should clear the choice error after choosing', (tester) async {
    await _pumpPage(tester, FakePollResponseRepository());

    await _tap(tester, _sendButton);
    expect(_choiceError, findsOneWidget);
    await _tap(tester, _choice(PollChoice.going));

    expect(_choiceError, findsNothing);
    expect(find.text(_choiceMissingMessage), findsNothing);
  });

  // REQ-062: the number of guests is a whole number: only digits stay in the field
  testWidgets('should keep only digits in the guest count', (tester) async {
    await _pumpPage(tester, FakePollResponseRepository());

    await _tap(tester, _choice(PollChoice.going));
    await _typeGuestCount(tester, '2a-');

    expect(_guestCountText(tester), '2');
  });

  // REQ-062: the server does not find the poll: warning on the form and the answer stays on screen
  testWidgets('should show poll not found returned by the server', (tester) async {
    final responses = FakePollResponseRepository()
      ..answerResult = const Result<PollAnswerError?>.success(PollAnswerError.pollNotFound);
    await _pumpPage(tester, responses);

    await _tap(tester, _choice(PollChoice.going));
    await _typeGuestCount(tester, '2');
    await _tap(tester, _sendButton);

    expect(responses.answered, hasLength(1));
    expect(_within(_formError, find.text(_notFoundMessage)), findsOneWidget);
    expect(toastFinder, findsNothing);
    expect(_isSelected(tester, PollChoice.going), isTrue);
    expect(_guestCountText(tester), '2');
  });

  // REQ-063: the page was opened before the deadline and the server refuses the answer: "Enquete encerrada." on the form
  testWidgets('should show the closed poll refusal inside the form', (tester) async {
    final responses = FakePollResponseRepository()
      ..answerResult = const Result<PollAnswerError?>.success(PollAnswerError.pollClosed);
    await _pumpPage(tester, responses);

    await _tap(tester, _choice(PollChoice.going));
    await _typeGuestCount(tester, '2');
    await _tap(tester, _sendButton);

    expect(responses.answered, hasLength(1));
    expect(_within(_formError, find.text(_closedMessage)), findsOneWidget);
    expect(toastFinder, findsNothing);
  });

  // REQ-062: João sends without internet: the failure shows on the form and "going" with 2 guests stays
  testWidgets('should keep the answer and show the failure when offline', (tester) async {
    final responses = FakePollResponseRepository()
      ..answerResult = const Result<PollAnswerError?>.failure(NetworkFailure());
    await _pumpPage(tester, responses);

    await _tap(tester, _choice(PollChoice.going));
    await _typeGuestCount(tester, '2');
    await _tap(tester, _sendButton);

    expect(responses.answered, hasLength(1));
    expect(_within(_formError, find.text(const NetworkFailure().message)), findsOneWidget);
    expect(toastFinder, findsNothing);
    expect(_isSelected(tester, PollChoice.going), isTrue);
    expect(_isSelected(tester, PollChoice.notGoing), isFalse);
    expect(_guestCountText(tester), '2');
    expect(_isSendEnabled(tester), isTrue);
  });

  // REQ-062: the check shows only when the answer is saved
  testWidgets('should show the check only after the answer is saved', (tester) async {
    await _pumpPage(tester, FakePollResponseRepository());

    await _tap(tester, _choice(PollChoice.going));
    await _typeGuestCount(tester, '2');
    await _tap(tester, _sendButton);

    expect(_within(_sendButton, find.byType(SuccessCheck)), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1300));
  });

  for (final (name, result) in [
    ('failure', const Result<PollAnswerError?>.failure(NetworkFailure())),
    ('refusal', const Result<PollAnswerError?>.success(PollAnswerError.pollClosed)),
  ]) {
    testWidgets('should show no check after a $name', (tester) async {
      await _pumpPage(tester, FakePollResponseRepository()..answerResult = result);

      await _tap(tester, _choice(PollChoice.going));
      await _typeGuestCount(tester, '2');
      await _tap(tester, _sendButton);

      expect(_formError, findsOneWidget);
      expect(_within(_sendButton, find.byType(SuccessCheck)), findsNothing);
      expect(_isSendEnabled(tester), isTrue);
      expect(tester.takeException(), isNull);
    });
  }

  // REQ-062: João taps send twice while the answer is being saved: 1 answer sent
  testWidgets('should send once on double tap', (tester) async {
    final held = Completer<Result<PollAnswerError?>>();
    final responses = FakePollResponseRepository()..answerHeld = held;
    await _pumpPage(tester, responses);
    await _tap(tester, _choice(PollChoice.going));
    await _typeGuestCount(tester, '2');
    await tester.ensureVisible(_sendButton);
    await tester.pumpAndSettle();

    await tester.tap(_sendButton);
    await tester.pump();
    await tester.tap(_sendButton, warnIfMissed: false);
    // The spinner never settles while the answer is held.
    await tester.pump(const Duration(milliseconds: 500));

    expect(responses.answered, hasLength(1));
    expect(_isSendEnabled(tester), isFalse);
    expect(_within(_sendButton, find.byType(CircularProgressIndicator)), findsOneWidget);

    held.complete(const Result<PollAnswerError?>.success(null));
    await tester.pumpAndSettle();
    // The success check of the button holds before the form is free again.
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(responses.answered, hasLength(1));
    expect(_isSendEnabled(tester), isTrue);
    expect(_within(_sendButton, find.byType(CircularProgressIndicator)), findsNothing);
  });

  // REQ-062: João already answered "going" taking 2: the form opens filled with it
  testWidgets('should fill the form with the saved answer', (tester) async {
    final responses = FakePollResponseRepository()
      ..mineResult = Result<PollResponse?>.success(_saved(PollChoice.going, 2));
    await _pumpPage(tester, responses);

    expect(_isSelected(tester, PollChoice.going), isTrue);
    expect(_isSelected(tester, PollChoice.notGoing), isFalse);
    expect(_guestCountText(tester), '2');
  });

  // REQ-062: João already answered "not going": it opens marked and no number is asked
  testWidgets('should fill not going without the guest count', (tester) async {
    final responses = FakePollResponseRepository()
      ..mineResult = Result<PollResponse?>.success(_saved(PollChoice.notGoing, 0));
    await _pumpPage(tester, responses);

    expect(_isSelected(tester, PollChoice.notGoing), isTrue);
    expect(_isSelected(tester, PollChoice.going), isFalse);
    expect(_guestCount, findsNothing);
  });

  // REQ-062: João has not answered yet: the form opens with nothing marked and no number asked
  testWidgets('should start empty without a saved answer', (tester) async {
    final responses = FakePollResponseRepository();
    await _pumpPage(tester, responses);

    expect(responses.lookedUp, ['a-dinner']);
    expect(_form, findsOneWidget);
    expect(_within(_choice(PollChoice.going), find.text('Vou')), findsOneWidget);
    expect(_within(_choice(PollChoice.notGoing), find.text('Não vou')), findsOneWidget);
    expect(_isSelected(tester, PollChoice.going), isFalse);
    expect(_isSelected(tester, PollChoice.notGoing), isFalse);
    expect(_guestCount, findsNothing);
    _expectNoError();
  });

  // REQ-062: the saved answer fails to load: the error stays below the deadline and trying again shows the form
  testWidgets('should retry loading the saved answer', (tester) async {
    final responses = FakePollResponseRepository()..mineResult = const Result<PollResponse?>.failure(NetworkFailure());
    await _pumpPage(tester, responses);
    final area = find.byKey(ActivityPollAnswerKeys.responseError);

    expect(_within(area, find.byKey(AsyncViewKeys.error)), findsOneWidget);
    expect(_within(area, find.byKey(StateViewsKeys.retry)), findsOneWidget);
    expect(find.text(_deadlineMessage), findsOneWidget);
    expect(_form, findsNothing);
    expect(responses.lookedUp, hasLength(1));

    responses.mineResult = null;
    await _tap(tester, find.byKey(StateViewsKeys.retry));

    expect(responses.lookedUp, hasLength(2));
    expect(_form, findsOneWidget);
    expect(find.byKey(AsyncViewKeys.error), findsNothing);
  });

  // REQ-062: the answer form enters as the third item of the staggered entrance of the page
  testWidgets('should stagger the form entrance', (tester) async {
    await _pumpPage(tester, FakePollResponseRepository());

    final entrance = find.ancestor(of: _form, matching: find.byType(StaggeredEntrance), matchRoot: true);
    expect(entrance, findsOneWidget);
    expect(tester.widget<StaggeredEntrance>(entrance).index, 2);
  });

  // REQ-062: with reduced motion the answer form shows without entrance animations
  testWidgets('should show the form with animations disabled', (tester) async {
    await pumpApp(
      tester,
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: const ActivityPollAnswerPage(activityId: 'a-dinner'),
        ),
      ),
      container: memberPollContainer(FakeMemberActivityRepository()..activities = [dinnerWithPoll]),
    );
    // One frame delivers the activity list and the next one the saved answer: nothing may still be moving.
    await tester.pump();
    await tester.pump();

    expect(_form, findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  // REQ-062
  testWidgets('should shake and vibrate once when sending without a choice', (tester) async {
    final responses = FakePollResponseRepository();
    await _pumpPage(tester, responses);
    final errorVibrations = _recordErrorVibrations(tester);

    await _tap(tester, _sendButton);

    final shake = tester.widget<ShakeOnError>(
      find.ancestor(of: _choiceError, matching: find.byType(ShakeOnError)).first,
    );
    expect(shake.trigger, _choiceMissingMessage);
    expect(shake.haptic, isNull);
    expect(errorVibrations(), 1);
    expect(responses.answered, isEmpty);
    expect(_within(_choiceError, find.text(_choiceMissingMessage)), findsOneWidget);
  });

  // REQ-062
  testWidgets('should shake the guest count when going without it', (tester) async {
    await _pumpPage(tester, FakePollResponseRepository());

    await _tap(tester, _choice(PollChoice.going));
    await _tap(tester, _sendButton);

    final shake = tester.widget<ShakeOnError>(
      find.ancestor(of: _guestCount, matching: find.byType(ShakeOnError)).first,
    );
    expect(shake.trigger, _guestCountMissingMessage);
  });
}
