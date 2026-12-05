import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activity_poll/presentation/pages/activity_poll_answer_page.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance;

import '../../../../helpers/member_activity_fakes.dart';
import '../../../../helpers/member_poll_fixtures.dart';
import '../../../../helpers/pump_app.dart';

const _notFoundMessage = 'Enquete não encontrada.';
const _deadlineMessage = 'Responda até 19/12 às 18h00';

Future<void> _pumpPage(
  WidgetTester tester,
  FakeMemberActivityRepository activities, {
  String activityId = 'a-dinner',
  ClubTimeZone timeZone = ClubTimeZone.saoPaulo,
}) async {
  await pumpApp(
    tester,
    ActivityPollAnswerPage(activityId: activityId),
    container: memberPollContainer(activities, timeZone: timeZone),
  );
  await tester.pumpAndSettle();
}

/// The key may sit on the text itself or on a widget around it.
Finder _inKey(Key key, String text) => find.descendant(of: find.byKey(key), matching: find.text(text), matchRoot: true);

void _expectNotFound() {
  expect(find.byKey(ActivityPollAnswerKeys.notFound), findsOneWidget);
  expect(find.text(_notFoundMessage), findsOneWidget);
  expect(find.byKey(ActivityPollAnswerKeys.deadline), findsNothing);
}

void main() {
  // REQ-052: the poll of the dinner of 20/12 shows the activity and the deadline 19/12 at 18h00
  testWidgets('should show the activity and the poll deadline', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [meetingWithoutPoll, dinnerWithPoll]);

    expect(find.byKey(ActivityPollAnswerKeys.page), findsOneWidget);
    expect(find.text('Enquete'), findsOneWidget);
    expect(_inKey(ActivityPollAnswerKeys.activityName, 'Jantar de confraternização'), findsOneWidget);
    expect(_inKey(ActivityPollAnswerKeys.activityDates, '20/12 · Confraternização'), findsOneWidget);
    expect(_inKey(ActivityPollAnswerKeys.deadline, _deadlineMessage), findsOneWidget);
    expect(find.byKey(ActivityPollAnswerKeys.notFound), findsNothing);
  });

  // REQ-052: the member of a Rondônia club sees the same deadline instant as 19/12 at 17h00
  testWidgets('should show the poll deadline on the member club clock', (tester) async {
    await _pumpPage(
      tester,
      FakeMemberActivityRepository()..activities = [dinnerWithPoll],
      timeZone: ClubTimeZone.portoVelho,
    );

    expect(_inKey(ActivityPollAnswerKeys.deadline, 'Responda até 19/12 às 17h00'), findsOneWidget);
  });

  // REQ-052: opening an activity that is not on the member list shows that the poll was not found
  testWidgets('should show poll not found when the activity is not on the list', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [dinnerWithPoll], activityId: 'a-unknown');

    _expectNotFound();
  });

  // REQ-052: opening an activity of the list without a poll shows that the poll was not found
  testWidgets('should show poll not found when the activity has no poll', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [meetingWithoutPoll], activityId: 'a-meeting');

    _expectNotFound();
  });

  // REQ-052: the list fails to load without internet: the error is shown and trying again asks for it again
  testWidgets('should retry loading the poll after a failure', (tester) async {
    final repository = FakeMemberActivityRepository()..result = const Result.failure(NetworkFailure());
    await _pumpPage(tester, repository);

    expect(find.byKey(AsyncViewKeys.error), findsOneWidget);
    expect(find.text(const NetworkFailure().message), findsOneWidget);
    expect(find.byKey(ActivityPollAnswerKeys.notFound), findsNothing);
    expect(repository.calls, 1);

    repository
      ..result = null
      ..activities = [dinnerWithPoll];
    await tester.tap(find.byKey(StateViewsKeys.retry));
    await tester.pumpAndSettle();

    expect(repository.calls, 2);
    expect(_inKey(ActivityPollAnswerKeys.deadline, _deadlineMessage), findsOneWidget);
  });

  // REQ-052: while the list loads there is neither a deadline nor a "not found" message
  testWidgets('should show loading while the list is held', (tester) async {
    final held = Completer<Result<List<MemberActivity>>>();
    final repository = FakeMemberActivityRepository()..held = held;
    await pumpApp(
      tester,
      const ActivityPollAnswerPage(activityId: 'a-dinner'),
      container: memberPollContainer(repository),
    );
    await tester.pump();

    expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);
    expect(find.byKey(ActivityPollAnswerKeys.deadline), findsNothing);
    expect(find.byKey(ActivityPollAnswerKeys.notFound), findsNothing);

    held.complete(Result.success([dinnerWithPoll]));
    await tester.pumpAndSettle();

    expect(find.byKey(ActivityPollAnswerKeys.deadline), findsOneWidget);
  });

  // REQ-052: the activity header and the deadline enter with the staggered effect
  testWidgets('should stagger the entrance of the header and the deadline', (tester) async {
    await _pumpPage(tester, FakeMemberActivityRepository()..activities = [dinnerWithPoll]);

    for (final key in [ActivityPollAnswerKeys.activityName, ActivityPollAnswerKeys.deadline]) {
      expect(
        find.ancestor(of: find.byKey(key), matching: find.byType(StaggeredEntrance), matchRoot: true),
        findsOneWidget,
      );
    }
  });

  // REQ-052: with reduced motion the deadline shows without entrance animations
  testWidgets('should show the deadline with animations disabled', (tester) async {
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
    // One frame delivers the data: nothing may still be moving after it.
    await tester.pump();

    expect(find.text(_deadlineMessage), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });
}
