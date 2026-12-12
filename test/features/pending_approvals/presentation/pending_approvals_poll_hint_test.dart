import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/widgets/poll_answer_hint.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/pages/pending_approvals_page.dart';
import 'package:tekton_core/tekton_core.dart' show AppTone, AppToneContext;

import '../../../helpers/attendance_approval_fakes.dart';
import '../../../helpers/membership_decision_fakes.dart';
import '../../../helpers/pending_attendance_fixtures.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/pump_ambient.dart';

final _day20 = DateTime(2026, 12, 20);
final _day21 = DateTime(2026, 12, 21);

final Activity _dinner = activityOn('act-dinner', 'Jantar de 20 de dezembro', _day20);

final Activity _campaign = Activity(
  id: 'act-campaign',
  clubId: 'club-a',
  activityTypeId: 'type-1',
  typeName: 'Campanha',
  name: 'Campanha de 20 e 21 de dezembro',
  startDate: _day20,
  endDate: _day21,
  points: 10,
);

final _joao = memberNamed('m-joao', 'João');
final _carlos = memberNamed('m-carlos', 'Carlos', 'Pereira');
final _pedro = memberNamed('m-pedro', 'Pedro', 'Lima');
final _antonio = memberNamed('m-antonio', 'Antônio', 'Souza');

ActivityPoll _pollOf(Activity activity) =>
    ActivityPoll(id: 'poll-${activity.id}', activityId: activity.id, deadline: DateTime.utc(2026, 12, 19, 3));

PollResultEntry _entry(String memberId, Map<DateTime, PollChoice>? choices) => PollResultEntry(
  memberId: memberId,
  fullName: memberId,
  response: choices == null ? null : PollResponse(memberId: memberId, choices: choices, guestCount: 0),
);

/// The poll and its result of each activity; an activity out of [polls] has no poll.
Future<void> _pumpPage(
  WidgetTester tester, {
  required List<PendingAttendance> pending,
  Map<String, ActivityPoll> polls = const {},
  Map<String, PollResult> results = const {},
  Future<ActivityPoll?> Function(String activityId)? pollOf,
  Future<PollResult> Function(String activityId)? resultOf,
}) async {
  await pumpApp(
    tester,
    const PendingApprovalsPage(),
    size: const Size(360, 1600),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        membershipDecisionRepositoryProvider.overrideWithValue(FakeMembershipDecisionRepository()),
        attendanceApprovalRepositoryProvider.overrideWithValue(
          FakeAttendanceApprovalRepository()..pendingAttendances = pending,
        ),
        activityPollProvider.overrideWith(
          (ref, activityId) => pollOf?.call(activityId) ?? Future.value(polls[activityId]),
        ),
        pollResultProvider.overrideWith(
          (ref, activityId) =>
              resultOf?.call(activityId) ??
              Future.value(results[activityId] ?? PollResult(days: [_day20], entries: const [])),
        ),
      ],
    ),
  );
  await pumpAmbient(tester);
}

Finder _hintOf(String attendanceId) => find.byKey(PendingApprovalsKeys.pollHint(attendanceId));

Finder _hintText(String attendanceId, String text) =>
    find.descendant(of: _hintOf(attendanceId), matching: find.text(text));

Color? _iconColorIn(WidgetTester tester, Finder hint) {
  final icon = find.descendant(of: hint, matching: find.byType(Icon));
  final widget = tester.widget<Icon>(icon);
  return widget.color ?? IconTheme.of(tester.element(icon)).color;
}

void main() {
  group('PendingApprovalsPage poll answer hint', () {
    // REQ-085: João answered "Vou" for 12/20 and marked attendance on 12/20: 1 "Disse que ia" hint
    testWidgets('should show Disse que ia beside João, who answered Vou', (tester) async {
      await _pumpPage(
        tester,
        pending: [pendingAttendanceOf('att-joao', activity: _dinner, member: _joao, day: _day20)],
        polls: {_dinner.id: _pollOf(_dinner)},
        results: {
          _dinner.id: PollResult(
            days: [_day20],
            entries: [
              _entry(_joao.id, {_day20: PollChoice.going}),
            ],
          ),
        },
      );

      expect(find.byType(PollAnswerHint), findsOneWidget);
      expect(_hintText('att-joao', S.saidGoing), findsOneWidget);
      expect(find.text(S.saidNotGoing), findsNothing);
    });

    // REQ-085: Carlos answered "Não vou" for 12/20 and marked attendance on 12/20: 1 "Disse que não ia" hint
    testWidgets('should show Disse que não ia beside Carlos, who answered Não vou', (tester) async {
      await _pumpPage(
        tester,
        pending: [pendingAttendanceOf('att-carlos', activity: _dinner, member: _carlos, day: _day20)],
        polls: {_dinner.id: _pollOf(_dinner)},
        results: {
          _dinner.id: PollResult(
            days: [_day20],
            entries: [
              _entry(_carlos.id, {_day20: PollChoice.notGoing}),
            ],
          ),
        },
      );

      expect(find.byType(PollAnswerHint), findsOneWidget);
      expect(_hintText('att-carlos', S.saidNotGoing), findsOneWidget);
      expect(find.text(S.saidGoing), findsNothing);
    });

    // REQ-085: Pedro did not answer and marked attendance on 12/20: 0 hints
    testWidgets('should show no hint beside Pedro, who did not answer', (tester) async {
      await _pumpPage(
        tester,
        pending: [pendingAttendanceOf('att-pedro', activity: _dinner, member: _pedro, day: _day20)],
        polls: {_dinner.id: _pollOf(_dinner)},
        results: {
          _dinner.id: PollResult(days: [_day20], entries: [_entry(_pedro.id, null)]),
        },
      );

      expect(find.byKey(PendingApprovalsKeys.attendance('att-pedro')), findsOneWidget);
      expect(find.byType(PollAnswerHint), findsNothing);
      expect(_hintOf('att-pedro'), findsNothing);
    });

    // REQ-085: João answered "Vou" for 12/20 and "Não vou" for 12/21, marked attendance on 12/21: 1 "Disse que não ia"
    testWidgets('should show the answer of the day of the attendance on a two-day event', (tester) async {
      await _pumpPage(
        tester,
        pending: [pendingAttendanceOf('att-joao-21', activity: _campaign, member: _joao, day: _day21)],
        polls: {_campaign.id: _pollOf(_campaign)},
        results: {
          _campaign.id: PollResult(
            days: [_day20, _day21],
            entries: [
              _entry(_joao.id, {_day20: PollChoice.going, _day21: PollChoice.notGoing}),
            ],
          ),
        },
      );

      expect(find.byType(PollAnswerHint), findsOneWidget);
      expect(_hintText('att-joao-21', S.saidNotGoing), findsOneWidget);
      expect(find.text(S.saidGoing), findsNothing);
    });

    // REQ-085: the board marked "Vou" for Antônio and he marked attendance: 1 "Disse que ia" hint
    testWidgets('should show Disse que ia beside Antônio, whose answer the board marked', (tester) async {
      // REQ-069: the answer the board marks reaches the result as the member's own answer.
      await _pumpPage(
        tester,
        pending: [pendingAttendanceOf('att-antonio', activity: _dinner, member: _antonio, day: _day20)],
        polls: {_dinner.id: _pollOf(_dinner)},
        results: {
          _dinner.id: PollResult(
            days: [_day20],
            entries: [
              _entry(_antonio.id, {_day20: PollChoice.going}),
            ],
          ),
        },
      );

      expect(find.byType(PollAnswerHint), findsOneWidget);
      expect(_hintText('att-antonio', S.saidGoing), findsOneWidget);
    });

    // REQ-085: meeting of 08/05 without a poll, João's attendance pending: 0 hints
    testWidgets('should show no hint on the meeting without a poll', (tester) async {
      await _pumpPage(
        tester,
        pending: [pendingAttendanceOf('att-joao', activity: meeting, member: _joao)],
        // A result that would read "Vou" must still show nothing, because the meeting has no poll.
        results: {
          meeting.id: PollResult(
            days: [meeting.startDate],
            entries: [
              _entry(_joao.id, {meeting.startDate: PollChoice.going}),
            ],
          ),
        },
      );

      expect(find.byKey(PendingApprovalsKeys.attendance('att-joao')), findsOneWidget);
      expect(find.byType(PollAnswerHint), findsNothing);
      expect(_hintOf('att-joao'), findsNothing);
    });

    // REQ-085: pending approvals with 1 "Disse que ia" and 1 "Disse que não ia": 1 hint in the success tone, 1 in the
    // warning tone, 0 effects
    testWidgets('should show one hint in the success tone and one in the warning tone, still', (tester) async {
      // Reduced motion stops the pulse of the count card, which loops forever and is not part of the hints.
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      await _pumpPage(
        tester,
        pending: [
          pendingAttendanceOf('att-joao', activity: _dinner, member: _joao, day: _day20),
          pendingAttendanceOf('att-carlos', activity: _dinner, member: _carlos, day: _day20),
        ],
        polls: {_dinner.id: _pollOf(_dinner)},
        results: {
          _dinner.id: PollResult(
            days: [_day20],
            entries: [
              _entry(_joao.id, {_day20: PollChoice.going}),
              _entry(_carlos.id, {_day20: PollChoice.notGoing}),
            ],
          ),
        },
      );

      expect(find.byType(PollAnswerHint), findsNWidgets(2));
      final context = tester.element(_hintOf('att-joao'));
      expect(_hintText('att-joao', S.saidGoing), findsOneWidget);
      expect(_iconColorIn(tester, _hintOf('att-joao')), context.tone(AppTone.success).accent);
      expect(_hintText('att-carlos', S.saidNotGoing), findsOneWidget);
      expect(_iconColorIn(tester, _hintOf('att-carlos')), context.tone(AppTone.warning).accent);

      // 0 effects: nothing inside the hints animates.
      expect(tester.hasRunningAnimations, isFalse);
      expect(
        find.descendant(
          of: find.byType(PollAnswerHint),
          matching: find.byWidgetPredicate((widget) => widget is ImplicitlyAnimatedWidget || widget is AnimatedWidget),
        ),
        findsNothing,
      );
    });

    testWidgets('should show no hint when the poll result fails', (tester) async {
      await _pumpPage(
        tester,
        pending: [pendingAttendanceOf('att-joao', activity: _dinner, member: _joao, day: _day20)],
        polls: {_dinner.id: _pollOf(_dinner)},
        resultOf: (_) => Future.error(Exception('offline')),
      );

      expect(find.byKey(PendingApprovalsKeys.attendance('att-joao')), findsOneWidget);
      expect(find.byType(PollAnswerHint), findsNothing);
    });

    testWidgets('should show no hint when the poll lookup fails', (tester) async {
      await _pumpPage(
        tester,
        pending: [pendingAttendanceOf('att-joao', activity: _dinner, member: _joao, day: _day20)],
        pollOf: (_) => Future.error(Exception('offline')),
        results: {
          _dinner.id: PollResult(
            days: [_day20],
            entries: [
              _entry(_joao.id, {_day20: PollChoice.going}),
            ],
          ),
        },
      );

      expect(find.byKey(PendingApprovalsKeys.attendance('att-joao')), findsOneWidget);
      expect(find.byType(PollAnswerHint), findsNothing);
    });

    testWidgets('should show no hint while the poll result is loading', (tester) async {
      final held = Completer<PollResult>();
      addTearDown(() {
        if (!held.isCompleted) held.complete(PollResult(days: [_day20], entries: const []));
      });
      await _pumpPage(
        tester,
        pending: [pendingAttendanceOf('att-joao', activity: _dinner, member: _joao, day: _day20)],
        polls: {_dinner.id: _pollOf(_dinner)},
        resultOf: (_) => held.future,
      );

      expect(find.byKey(PendingApprovalsKeys.attendance('att-joao')), findsOneWidget);
      expect(find.byType(PollAnswerHint), findsNothing);
    });
  });
}
