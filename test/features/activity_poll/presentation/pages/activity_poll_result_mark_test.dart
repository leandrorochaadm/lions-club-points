import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/providers/url_opener_provider.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_answer_error.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/presentation/pages/activity_poll_result_page.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AnimatedProgressBar;

import '../../../../helpers/poll_response_fakes.dart';
import '../../../../helpers/poll_result_fakes.dart';
import '../../../../helpers/pump_app.dart';

const _guestCountMissingMessage = 'Informe quantas pessoas você leva. Se for sozinho, deixe 0.';

final _sheet = find.byKey(ActivityPollResultKeys.markSheet);
final _sendButton = find.byKey(ActivityPollAnswerKeys.sendButton);
final _guestCount = find.byKey(ActivityPollAnswerKeys.guestCount);

PollResultEntry _entry(String memberId, String fullName, Map<DateTime, PollChoice> choices, {int guestCount = 0}) =>
    PollResultEntry(
      memberId: memberId,
      fullName: fullName,
      response: PollResponse(memberId: memberId, choices: choices, guestCount: guestCount),
    );

PollResultEntry _pending(String memberId, String fullName, {String? whatsApp}) =>
    PollResultEntry(memberId: memberId, fullName: fullName, response: null, whatsApp: whatsApp);

final _joaoGoing = _entry('joao', 'João Silva', {dinnerDay: PollChoice.going});
final _antonioPending = _pending('antonio', 'Antônio Pereira');
final _carlosPending = _pending('carlos', 'Carlos Menezes', whatsApp: '69999990004');
final _presidentPending = _pending('paulo', 'Paulo Ramos', whatsApp: '69999990001');

/// João goes alone (total 1); Antônio, Carlos and the president Paulo have not answered.
FakePollResultRepository _before() =>
    FakePollResultRepository()
      ..ofActivityResult = Result.success([_joaoGoing, _antonioPending, _carlosPending, _presidentPending]);

ProviderContainer _container(FakePollResultRepository results, {DateTime? now}) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    pollResultRepositoryProvider.overrideWithValue(results),
    activityByIdProvider('a1').overrideWith((ref) => Future.value(dinnerActivity())),
    urlOpenerProvider.overrideWithValue((url) async => true),
    nowProvider.overrideWithValue(now ?? beforeDinnerDeadline),
  ],
);

Future<void> _pumpPage(WidgetTester tester, ProviderContainer container) async {
  await pumpApp(tester, const ActivityPollResultPage(activityId: 'a1'), container: container);
  await tester.pumpAndSettle();
}

/// The key may sit on the widget itself or on a widget around it.
Finder _within(Finder of, Finder matching) => find.descendant(of: of, matching: matching, matchRoot: true);

Finder _inSheet(Finder matching) => _within(_sheet, matching);

Finder _choice(PollChoice choice) => _inSheet(find.byKey(ActivityPollAnswerKeys.choice(dinnerDay, choice.apiValue)));

Finder _total(int count) => _within(find.byKey(ActivityPollResultKeys.total), find.text(S.pollTotalPeople(count)));

int _withoutResponseCount(WidgetTester tester, List<String> memberIds) =>
    memberIds.where((id) => tester.any(find.byKey(ActivityPollResultKeys.noResponse(id)))).length;

const _allMembers = ['joao', 'antonio', 'carlos', 'paulo'];

bool _isSendEnabled(WidgetTester tester) =>
    tester.widget<TextButton>(_within(_inSheet(_sendButton), find.byType(TextButton))).onPressed != null;

bool _isSelected(WidgetTester tester, PollChoice choice) => tester
    .widget<SegmentedButton<PollChoice>>(
      find.ancestor(of: _choice(choice), matching: find.byType(SegmentedButton<PollChoice>)),
    )
    .selected
    .contains(choice);

String _guestCountText(WidgetTester tester) =>
    tester.widget<EditableText>(_within(_inSheet(_guestCount), find.byType(EditableText))).controller.text;

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// The result is a scrolling list: brings the mark button of [memberId] into view and opens its sheet.
Future<void> _openMark(WidgetTester tester, String memberId) async {
  final button = find.byKey(ActivityPollResultKeys.mark(memberId)).first;
  await tester.scrollUntilVisible(button, 200, scrollable: find.byType(Scrollable).first);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _typeGuestCount(WidgetTester tester, String text) async {
  await tester.enterText(_within(_inSheet(_guestCount), find.byType(EditableText)), text);
  await tester.pumpAndSettle();
}

/// Marks [choice] for [memberId] in the sheet; [guests] is typed only when going.
Future<void> _mark(WidgetTester tester, String memberId, PollChoice choice, {int? guests}) async {
  await _openMark(tester, memberId);
  expect(_sheet, findsOneWidget);
  await _tap(tester, _choice(choice));
  if (guests != null) await _typeGuestCount(tester, '$guests');
  await _tap(tester, _inSheet(_sendButton));
  // The sheet closes after the success check of the button.
  await tester.pump(const Duration(milliseconds: 1300));
  await tester.pumpAndSettle();
}

/// The total sits at the top of the list, which the mark of a member further down scrolls away.
Future<void> _scrollToTotal(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.byKey(ActivityPollResultKeys.total),
    -200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void _expectMarked(FakePollResultRepository results, String memberId, PollChoice choice, int guestCount) {
  expect(results.marked, hasLength(1));
  expect(results.marked.single.activityId, 'a1');
  expect(results.marked.single.memberId, memberId);
  expect(results.marked.single.choices, {dinnerDay: choice});
  expect(results.marked.single.guestCount, guestCount);
}

double _progress(WidgetTester tester) => tester.widget<AnimatedProgressBar>(find.byType(AnimatedProgressBar)).value;

void main() {
  // REQ-067: how many members answered the poll of the whole event, and it follows a new mark (REQ-069)
  testWidgets('should show how many members answered and update it after a mark', (tester) async {
    final results = _before();
    await _pumpPage(tester, _container(results));
    expect(find.text(S.pollAnsweredCount(1, 4)), findsOneWidget);
    expect(_progress(tester), 0.25);

    results.ofActivityResult = Result.success([
      _joaoGoing,
      _entry('antonio', 'Antônio Pereira', {dinnerDay: PollChoice.going}),
      _carlosPending,
      _presidentPending,
    ]);
    await _mark(tester, 'antonio', PollChoice.going, guests: 0);

    await _scrollToTotal(tester);
    expect(find.text(S.pollAnsweredCount(2, 4)), findsOneWidget);
    expect(_progress(tester), 0.5);
  });

  // REQ-069: the board marks "going" for Antônio, without guests: 1 name less in "Sem resposta", total of people +1
  testWidgets('should mark going for Antônio and update the result', (tester) async {
    final results = _before();
    await _pumpPage(tester, _container(results));
    await _scrollToTotal(tester);
    expect(_total(1), findsOneWidget);
    expect(_withoutResponseCount(tester, _allMembers), 3);

    // What the server answers once the mark is saved.
    results.ofActivityResult = Result.success([
      _joaoGoing,
      _entry('antonio', 'Antônio Pereira', {dinnerDay: PollChoice.going}),
      _carlosPending,
      _presidentPending,
    ]);
    await _mark(tester, 'antonio', PollChoice.going, guests: 0);

    _expectMarked(results, 'antonio', PollChoice.going, 0);
    expect(_sheet, findsNothing);
    expect(results.lookedUp, ['a1', 'a1']);
    await _scrollToTotal(tester);
    expect(_total(2), findsOneWidget);
    expect(find.byKey(ActivityPollResultKeys.noResponse('antonio')), findsNothing);
    expect(_withoutResponseCount(tester, _allMembers), 2);
  });

  // REQ-069: the board calls Carlos and marks "not going": 1 name less in "Sem resposta", total of people +0
  testWidgets('should mark not going for Carlos and keep the total', (tester) async {
    final results = _before();
    await _pumpPage(tester, _container(results));

    results.ofActivityResult = Result.success([
      _joaoGoing,
      _antonioPending,
      _entry('carlos', 'Carlos Menezes', {dinnerDay: PollChoice.notGoing}),
      _presidentPending,
    ]);
    await _mark(tester, 'carlos', PollChoice.notGoing);

    _expectMarked(results, 'carlos', PollChoice.notGoing, 0);
    expect(_sheet, findsNothing);
    expect(results.lookedUp, ['a1', 'a1']);
    await _scrollToTotal(tester);
    expect(_total(1), findsOneWidget);
    expect(find.byKey(ActivityPollResultKeys.noResponse('carlos')), findsNothing);
    expect(_withoutResponseCount(tester, _allMembers), 2);
  });

  // REQ-069: the president answers "going" and takes 1: total of people +2
  testWidgets('should let the president mark his own going with 1 guest', (tester) async {
    final results = _before();
    await _pumpPage(tester, _container(results));

    results.ofActivityResult = Result.success([
      _joaoGoing,
      _antonioPending,
      _carlosPending,
      _entry('paulo', 'Paulo Ramos', {dinnerDay: PollChoice.going}, guestCount: 1),
    ]);
    await _mark(tester, 'paulo', PollChoice.going, guests: 1);

    _expectMarked(results, 'paulo', PollChoice.going, 1);
    expect(_sheet, findsNothing);
    await _scrollToTotal(tester);
    expect(_total(3), findsOneWidget);
    expect(find.byKey(ActivityPollResultKeys.noResponse('paulo')), findsNothing);
  });

  // REQ-069: deadline 19/12 at 18h00; at 19h00 Carlos calls and the board marks "going": 1 answer accepted
  testWidgets('should accept the mark after the deadline of the poll', (tester) async {
    final results = _before();
    // 19/12 at 19h00 in Brasília, one hour after the deadline of the poll.
    final afterDeadline = DateTime.utc(2026, 12, 19, 22);
    expect(afterDeadline.isAfter(dinnerPoll.deadline), isTrue);
    await _pumpPage(tester, _container(results, now: afterDeadline));

    results.ofActivityResult = Result.success([
      _joaoGoing,
      _antonioPending,
      _entry('carlos', 'Carlos Menezes', {dinnerDay: PollChoice.going}),
      _presidentPending,
    ]);
    await _mark(tester, 'carlos', PollChoice.going, guests: 0);

    _expectMarked(results, 'carlos', PollChoice.going, 0);
    expect(_sheet, findsNothing);
    expect(find.text(S.pollClosed), findsNothing);
    await _scrollToTotal(tester);
    expect(_total(2), findsOneWidget);
    expect(find.byKey(ActivityPollResultKeys.noResponse('carlos')), findsNothing);
  });

  // REQ-069: the mark action sits next to every name, in "Sem resposta" and in the lists of the days
  testWidgets('should show the mark button next to every name', (tester) async {
    await _pumpPage(
      tester,
      _container(
        FakePollResultRepository()
          ..ofActivityResult = Result.success([
            _joaoGoing,
            _entry('maria', 'Maria Souza', {dinnerDay: PollChoice.notGoing}),
            _carlosPending,
          ]),
      ),
    );

    for (final memberId in ['joao', 'maria', 'carlos']) {
      final button = find.byKey(ActivityPollResultKeys.mark(memberId));
      await tester.scrollUntilVisible(button, 200, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      expect(_within(button, find.text(S.markPollAnswer)), findsOneWidget);
    }
    expect(
      find.descendant(
        of: find.byKey(ActivityPollResultKeys.noResponse('carlos')),
        matching: find.byKey(ActivityPollResultKeys.mark('carlos')),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(ActivityPollResultKeys.day(dinnerDay)),
        matching: find.byKey(ActivityPollResultKeys.mark('joao')),
      ),
      findsOneWidget,
    );
  });

  // REQ-069: the sheet shows whose answer is being marked
  testWidgets('should show the name of the member in the sheet', (tester) async {
    await _pumpPage(tester, _container(_before()));

    await _openMark(tester, 'antonio');

    expect(_inSheet(find.text('Antônio Pereira')), findsOneWidget);
  });

  // REQ-069: João already answered "going" taking 2: the sheet opens filled with his answer
  testWidgets('should open the sheet filled with the saved answer', (tester) async {
    await _pumpPage(
      tester,
      _container(
        FakePollResultRepository()
          ..ofActivityResult = Result.success([
            _entry('joao', 'João Silva', {dinnerDay: PollChoice.going}, guestCount: 2),
          ]),
      ),
    );

    await _openMark(tester, 'joao');

    expect(_isSelected(tester, PollChoice.going), isTrue);
    expect(_isSelected(tester, PollChoice.notGoing), isFalse);
    expect(_guestCountText(tester), '2');
  });

  // REQ-069: the mark fails without internet: the error shows in the sheet, which stays open
  testWidgets('should show the failure inside the sheet', (tester) async {
    final results = _before()..markResult = const Result.failure(NetworkFailure());
    await _pumpPage(tester, _container(results));

    await _mark(tester, 'antonio', PollChoice.going, guests: 0);

    expect(results.marked, hasLength(1));
    expect(_sheet, findsOneWidget);
    expect(_inSheet(find.text(const NetworkFailure().message)), findsOneWidget);
    expect(results.lookedUp, ['a1']);
    expect(find.byKey(ActivityPollResultKeys.noResponse('antonio')), findsOneWidget);
  });

  // REQ-069: "going" without the number of guests: 0 answers saved, the warning shows in the sheet
  testWidgets('should ask the guest count inside the sheet', (tester) async {
    final results = _before();
    await _pumpPage(tester, _container(results));

    await _mark(tester, 'antonio', PollChoice.going);

    expect(results.marked, isEmpty);
    expect(_sheet, findsOneWidget);
    expect(_within(_inSheet(_guestCount), find.text(_guestCountMissingMessage)), findsOneWidget);
  });

  // REQ-069: a refusal from the server shows in the sheet
  testWidgets('should show a refusal inside the sheet', (tester) async {
    final results = _before()..markResult = const Result<PollAnswerError?>.success(PollAnswerError.pollNotFound);
    await _pumpPage(tester, _container(results));

    await _mark(tester, 'antonio', PollChoice.notGoing);

    expect(results.marked, hasLength(1));
    expect(_sheet, findsOneWidget);
    expect(_inSheet(find.byKey(ActivityPollAnswerKeys.formError)), findsOneWidget);
    expect(results.lookedUp, ['a1']);
  });

  // REQ-069: the board taps send twice while the mark is being saved: 1 answer marked
  testWidgets('should mark once on double tap', (tester) async {
    final held = Completer<Result<PollAnswerError?>>();
    final results = _before()..markHeld = held;
    await _pumpPage(tester, _container(results));
    await _openMark(tester, 'antonio');
    await _tap(tester, _choice(PollChoice.going));
    await _typeGuestCount(tester, '0');
    await tester.ensureVisible(_inSheet(_sendButton));
    await tester.pumpAndSettle();

    await tester.tap(_inSheet(_sendButton));
    await tester.pump();
    await tester.tap(_inSheet(_sendButton), warnIfMissed: false);
    // The spinner never settles while the mark is held.
    await tester.pump(const Duration(milliseconds: 500));

    expect(results.marked, hasLength(1));
    expect(_isSendEnabled(tester), isFalse);
    expect(_within(_inSheet(_sendButton), find.byType(CircularProgressIndicator)), findsOneWidget);

    held.complete(const Result<PollAnswerError?>.success(null));
    await tester.pumpAndSettle();
    // The sheet closes after the success check of the button.
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pumpAndSettle();

    expect(results.marked, hasLength(1));
    expect(_sheet, findsNothing);
  });
}
