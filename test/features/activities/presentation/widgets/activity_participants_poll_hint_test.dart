import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/presentation/widgets/activity_participants.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/activity_poll.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_choice.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_response.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result_entry.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/widgets/poll_answer_hint.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';

import '../../../../helpers/attendance_approval_fakes.dart';
import '../../../../helpers/pending_attendance_fixtures.dart';
import '../../../../helpers/pump_app.dart';

const _activityId = 'act-dinner';
const _attendanceId = 'att-joao';

final _day20 = DateTime(2026, 12, 20);

final _joao = memberNamed('m-joao', 'João');
final _members = <Member>[_joao];

final _poll = ActivityPoll(id: 'poll-dinner', activityId: _activityId, deadline: DateTime.utc(2026, 12, 19, 3));

PollResult _resultOf(Map<DateTime, PollChoice>? choices) => PollResult(
  days: [_day20],
  entries: [
    PollResultEntry(
      memberId: _joao.id,
      fullName: 'João Silva',
      response: choices == null ? null : PollResponse(memberId: _joao.id, choices: choices, guestCount: 0),
    ),
  ],
);

/// João's pending attendance at the dinner of 12/20, on the attendance list of the board.
Future<void> _pump(WidgetTester tester, {required ActivityPoll? poll, required PollResult result}) async {
  await pumpApp(
    tester,
    Scaffold(
      body: SingleChildScrollView(
        child: ActivityParticipants(
          activityId: _activityId,
          members: _members,
          marked: const {},
          enabled: true,
          onToggle: (_) {},
          onMarkAll: (_) {},
          onUnmarkAll: () {},
          onApproved: (_) {},
        ),
      ),
    ),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        attendanceApprovalRepositoryProvider.overrideWithValue(
          FakeAttendanceApprovalRepository()
            ..activityAttendances = [
              Attendance(
                id: _attendanceId,
                activityId: _activityId,
                memberId: _joao.id,
                day: _day20,
                status: AttendanceStatus.pending,
              ),
            ],
        ),
        activityPollProvider.overrideWith((ref, _) async => poll),
        pollResultProvider.overrideWith((ref, _) async => result),
      ],
    ),
    reduceMotion: true,
  );
  await tester.pumpAndSettle();
}

final _hint = find.byKey(ActivityFormKeys.participantPollHint(_attendanceId));

void main() {
  group('ActivityParticipants poll answer hint', () {
    // REQ-085: João answered "Vou" for 12/20 and marked attendance on 12/20: 1 "Disse que ia" hint
    testWidgets('should show Disse que ia on the decision row of João', (tester) async {
      await _pump(tester, poll: _poll, result: _resultOf({_day20: PollChoice.going}));

      expect(find.byKey(ActivityFormKeys.participantDecision(_joao.id)), findsOneWidget);
      expect(find.byType(PollAnswerHint), findsOneWidget);
      expect(find.descendant(of: _hint, matching: find.text(S.saidGoing)), findsOneWidget);
    });

    // REQ-085: Carlos answered "Não vou" for 12/20 and marked attendance on 12/20: 1 "Disse que não ia" hint
    testWidgets('should show Disse que não ia on the decision row when the answer was Não vou', (tester) async {
      await _pump(tester, poll: _poll, result: _resultOf({_day20: PollChoice.notGoing}));

      expect(find.byType(PollAnswerHint), findsOneWidget);
      expect(find.descendant(of: _hint, matching: find.text(S.saidNotGoing)), findsOneWidget);
    });

    // REQ-085: Pedro did not answer and marked attendance on 12/20: 0 hints
    testWidgets('should show no hint when the member did not answer', (tester) async {
      await _pump(tester, poll: _poll, result: _resultOf(null));

      expect(find.byKey(ActivityFormKeys.participantDecision(_joao.id)), findsOneWidget);
      expect(find.byType(PollAnswerHint), findsNothing);
      expect(_hint, findsNothing);
    });

    // REQ-085: meeting of 08/05 without a poll, João's attendance pending: 0 hints
    testWidgets('should show no hint when the activity has no poll', (tester) async {
      await _pump(tester, poll: null, result: _resultOf({_day20: PollChoice.going}));

      expect(find.byKey(ActivityFormKeys.participantDecision(_joao.id)), findsOneWidget);
      expect(find.byType(PollAnswerHint), findsNothing);
      expect(_hint, findsNothing);
    });
  });
}
