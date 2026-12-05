import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activities/presentation/providers/activity_providers.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/presentation/pages/activity_poll_result_page.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance;

import '../../../../helpers/poll_response_fakes.dart';
import '../../../../helpers/poll_result_fakes.dart';
import '../../../../helpers/pump_app.dart';

final DateTime _day21 = DateTime(2026, 12, 21);
final DateTime _day22 = DateTime(2026, 12, 22);

PollResultEntry _entry(String memberId, String fullName, Map<DateTime, PollChoice> choices, {int guestCount = 0}) =>
    PollResultEntry(
      memberId: memberId,
      fullName: fullName,
      response: PollResponse(memberId: memberId, choices: choices, guestCount: guestCount),
    );

ProviderContainer _container(FakePollResultRepository results, {Future<Activity> Function()? activity}) =>
    ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        pollResultRepositoryProvider.overrideWithValue(results),
        activityByIdProvider('a1').overrideWith((ref) => activity?.call() ?? Future.value(dinnerActivity())),
      ],
    );

FakePollResultRepository _answers(List<PollResultEntry> entries) =>
    FakePollResultRepository()..ofActivityResult = Result.success(entries);

Future<void> _pumpPage(WidgetTester tester, ProviderContainer container) async {
  await pumpApp(tester, const ActivityPollResultPage(activityId: 'a1'), container: container);
  await tester.pumpAndSettle();
}

/// The key may sit on the text itself or on a widget around it.
Finder _inKey(Key key, String text) => find.descendant(of: find.byKey(key), matching: find.text(text), matchRoot: true);

Finder _onDay(DateTime day, String text) => _inKey(ActivityPollResultKeys.day(day), text);

void main() {
  // REQ-067: at the dinner of 20/12, João goes and brings 2 guests: total of people is 3
  testWidgets('should show the total of people of a single-day dinner', (tester) async {
    await _pumpPage(
      tester,
      _container(
        _answers([
          _entry('m1', 'João Silva', {dinnerDay: PollChoice.going}, guestCount: 2),
        ]),
      ),
    );

    expect(find.byKey(ActivityPollResultKeys.page), findsOneWidget);
    expect(_inKey(ActivityPollResultKeys.total, 'Total de pessoas: 3'), findsOneWidget);
    expect(_onDay(dinnerDay, 'João Silva — vai'), findsOneWidget);
  });

  // REQ-067: in the campaign of 20 to 22/12, João brings 2 and marks "going" on 21 and 22: total 3,
  // days 21 and 22 show "João Silva — vai" and day 20 shows "João Silva — não vai"
  testWidgets('should count the campaign people once and list João on each day', (tester) async {
    await _pumpPage(
      tester,
      _container(
        _answers([
          _entry('m1', 'João Silva', {
            dinnerDay: PollChoice.notGoing,
            _day21: PollChoice.going,
            _day22: PollChoice.going,
          }, guestCount: 2),
        ]),
        activity: () async => dinnerActivity(endDate: _day22),
      ),
    );

    expect(_inKey(ActivityPollResultKeys.total, 'Total de pessoas: 3'), findsOneWidget);
    expect(_onDay(dinnerDay, 'João Silva — não vai'), findsOneWidget);
    expect(_onDay(dinnerDay, 'João Silva — vai'), findsNothing);
    expect(_onDay(_day21, 'João Silva — vai'), findsOneWidget);
    expect(_onDay(_day22, 'João Silva — vai'), findsOneWidget);
    expect(_onDay(_day21, 'João Silva — não vai'), findsNothing);
    expect(_onDay(_day22, 'João Silva — não vai'), findsNothing);
  });

  // REQ-067: at the dinner of 20/12, João goes and brings 2 and Maria does not go: total 3
  testWidgets('should not count who is not going in the total', (tester) async {
    await _pumpPage(
      tester,
      _container(
        _answers([
          _entry('m1', 'João Silva', {dinnerDay: PollChoice.going}, guestCount: 2),
          _entry('m2', 'Maria Souza', {dinnerDay: PollChoice.notGoing}),
        ]),
      ),
    );

    expect(_inKey(ActivityPollResultKeys.total, 'Total de pessoas: 3'), findsOneWidget);
    expect(_onDay(dinnerDay, 'João Silva — vai'), findsOneWidget);
    expect(_onDay(dinnerDay, 'Maria Souza — não vai'), findsOneWidget);
  });

  // REQ-067: the lists of each day are in alphabetical order
  testWidgets('should list the members of a day in alphabetical order', (tester) async {
    await _pumpPage(
      tester,
      _container(
        _answers([
          _entry('m3', 'Pedro Alves', {dinnerDay: PollChoice.going}),
          _entry('m1', 'Ana Lima', {dinnerDay: PollChoice.going}),
          _entry('m4', 'Zélia Rocha', {dinnerDay: PollChoice.notGoing}),
          _entry('m2', 'Bruno Costa', {dinnerDay: PollChoice.notGoing}),
        ]),
      ),
    );

    double top(String text) => tester.getTopLeft(_onDay(dinnerDay, text)).dy;
    expect(top('Ana Lima — vai'), lessThan(top('Pedro Alves — vai')));
    expect(top('Bruno Costa — não vai'), lessThan(top('Zélia Rocha — não vai')));
  });

  // REQ-067: the campaign shows one section per day, from the first to the last day
  testWidgets('should show one section per day of the campaign in order', (tester) async {
    await _pumpPage(
      tester,
      _container(
        _answers([
          _entry('m1', 'João Silva', {_day21: PollChoice.going}),
        ]),
        activity: () async => dinnerActivity(endDate: _day22),
      ),
    );

    final days = [dinnerDay, _day21, _day22];
    for (final day in days) {
      expect(find.byKey(ActivityPollResultKeys.day(day)), findsOneWidget);
    }
    double top(DateTime day) => tester.getTopLeft(find.byKey(ActivityPollResultKeys.day(day))).dy;
    expect(top(dinnerDay), lessThan(top(_day21)));
    expect(top(_day21), lessThan(top(_day22)));
  });

  // REQ-067: there is no count of people per day, only the total of the whole event
  testWidgets('should not show a count of people per day', (tester) async {
    await _pumpPage(
      tester,
      _container(
        _answers([
          _entry('m1', 'João Silva', {dinnerDay: PollChoice.notGoing, _day21: PollChoice.going}, guestCount: 2),
        ]),
        activity: () async => dinnerActivity(endDate: _day22),
      ),
    );

    expect(find.textContaining('Total'), findsOneWidget);
    expect(_inKey(ActivityPollResultKeys.total, 'Total de pessoas: 3'), findsOneWidget);
  });

  // REQ-067: while the result loads there is neither a total nor a day section
  testWidgets('should show loading while the activity is held', (tester) async {
    final held = Completer<Activity>();
    await pumpApp(
      tester,
      const ActivityPollResultPage(activityId: 'a1'),
      container: _container(
        _answers([
          _entry('m1', 'João Silva', {dinnerDay: PollChoice.going}, guestCount: 2),
        ]),
        activity: () => held.future,
      ),
    );
    await tester.pump();

    expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);
    expect(find.byKey(ActivityPollResultKeys.total), findsNothing);
    expect(find.byKey(ActivityPollResultKeys.day(dinnerDay)), findsNothing);

    held.complete(dinnerActivity());
    await tester.pumpAndSettle();

    expect(_inKey(ActivityPollResultKeys.total, 'Total de pessoas: 3'), findsOneWidget);
  });

  // REQ-067: the answers fail to load without internet: the error is shown and trying again asks for them again
  testWidgets('should retry loading the result after a failure', (tester) async {
    final results = FakePollResultRepository()..ofActivityResult = const Result.failure(NetworkFailure());
    await _pumpPage(tester, _container(results));

    expect(find.byKey(AsyncViewKeys.error), findsOneWidget);
    expect(find.text(const NetworkFailure().message), findsOneWidget);
    expect(find.byKey(ActivityPollResultKeys.total), findsNothing);
    expect(results.lookedUp, ['a1']);

    results.ofActivityResult = Result.success([
      _entry('m1', 'João Silva', {dinnerDay: PollChoice.going}, guestCount: 2),
    ]);
    await tester.tap(find.byKey(StateViewsKeys.retry));
    await tester.pumpAndSettle();

    expect(results.lookedUp, ['a1', 'a1']);
    expect(_inKey(ActivityPollResultKeys.total, 'Total de pessoas: 3'), findsOneWidget);
  });

  // REQ-067: the total enters with the staggered effect
  testWidgets('should stagger the entrance of the total', (tester) async {
    await _pumpPage(
      tester,
      _container(
        _answers([
          _entry('m1', 'João Silva', {dinnerDay: PollChoice.going}, guestCount: 2),
        ]),
      ),
    );

    expect(
      find.ancestor(
        of: find.byKey(ActivityPollResultKeys.total),
        matching: find.byType(StaggeredEntrance),
        matchRoot: true,
      ),
      findsOneWidget,
    );
  });

  // REQ-067: with reduced motion the total shows without entrance animations
  testWidgets('should show the total with animations disabled', (tester) async {
    await pumpApp(
      tester,
      Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: true),
          child: const ActivityPollResultPage(activityId: 'a1'),
        ),
      ),
      container: _container(
        _answers([
          _entry('m1', 'João Silva', {dinnerDay: PollChoice.going}, guestCount: 2),
        ]),
      ),
    );
    // One frame delivers the data: nothing may still be moving after it.
    await tester.pump();

    expect(find.text('Total de pessoas: 3'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
