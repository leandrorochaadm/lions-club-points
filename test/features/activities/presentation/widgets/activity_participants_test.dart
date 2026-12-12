import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/activities/presentation/widgets/activity_participants.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_status.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/attendance/presentation/widgets/attendance_status_badge.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/members/domain/entities/member.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';
import 'package:tekton_core/tekton_core.dart' show AppSelectableTile;

import '../../../../helpers/attendance_approval_fakes.dart';
import '../../../../helpers/pending_attendance_fixtures.dart';
import '../../../../helpers/pump_app.dart';

const _activityId = 'a1';
const _attendanceId = 'att-joao';
const _year = LionsYear(2026);

final _joao = memberNamed('m-joao', 'João');
final _maria = memberNamed('m-maria', 'Maria', 'Souza');
final _members = <Member>[_joao, _maria];

/// João's attendance at the meeting of 05/08.
Attendance _attendanceOfJoao(AttendanceStatus status) => Attendance(
  id: _attendanceId,
  activityId: _activityId,
  memberId: _joao.id,
  day: DateTime(2026, 8, 5),
  status: status,
);

FakeAttendanceApprovalRepository _repositoryWith(AttendanceStatus status) =>
    FakeAttendanceApprovalRepository()..activityAttendances = [_attendanceOfJoao(status)];

/// Holds the marked members the way the form does.
class _Host extends StatefulWidget {
  const _Host({required this.activityId, required this.marked, required this.enabled, required this.approved});

  final String? activityId;
  final Set<String> marked;
  final bool enabled;
  final List<String> approved;

  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  late final Set<String> _marked = {...widget.marked};

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SingleChildScrollView(
      child: ActivityParticipants(
        activityId: widget.activityId,
        members: _members,
        marked: {..._marked},
        enabled: widget.enabled,
        onToggle: (id) => setState(() => _marked.contains(id) ? _marked.remove(id) : _marked.add(id)),
        onMarkAll: (ids) => setState(() => _marked.addAll(ids)),
        onUnmarkAll: () => setState(_marked.clear),
        onApproved: (id) {
          widget.approved.add(id);
          setState(() => _marked.add(id));
        },
      ),
    ),
  );
}

class _Screen {
  /// How many times the ranking of the Club was read.
  int rankingReads = 0;

  /// The member ids received by `onApproved`.
  final List<String> approved = [];
}

Future<_Screen> _pump(
  WidgetTester tester,
  FakeAttendanceApprovalRepository repository, {
  String? activityId = _activityId,
  Set<String> marked = const {},
  bool enabled = true,
  bool settle = true,
}) async {
  final screen = _Screen();
  final ranking = clubRankingProvider('c1', _year);
  final container = ProviderContainer(
    retry: (_, _) => null,
    overrides: [
      attendanceApprovalRepositoryProvider.overrideWithValue(repository),
      activityPollProvider.overrideWith((ref, _) async => null),
      pollResultProvider.overrideWith((ref, _) async => const PollResult(days: [], entries: [])),
      ranking.overrideWith((ref) async {
        screen.rankingReads++;
        return Ranking(year: _year, entries: const [], status: YearStatus.open(_year), hasActivity: true);
      }),
    ],
  );
  // Keeps the ranking alive, so that invalidating it reads it again.
  container.listen(ranking, (_, _) {});

  await pumpApp(
    tester,
    _Host(activityId: activityId, marked: marked, enabled: enabled, approved: screen.approved),
    container: container,
    reduceMotion: true,
  );
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await _pumpFrames(tester);
  }
  return screen;
}

/// Pumps frames without settling, so that a running progress indicator does not hang the test.
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _tap(WidgetTester tester, Key key) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
}

final _decision = ActivityFormKeys.participantDecision('m-joao');
final _status = ActivityFormKeys.participantStatus('m-joao');
final _approve = ActivityFormKeys.participantApprove(_attendanceId);
final _reject = ActivityFormKeys.participantReject(_attendanceId);
final _joaoTile = ActivityFormKeys.participantTile('m-joao');
final _mariaTile = ActivityFormKeys.participantTile('m-maria');

Finder _inStatus(String text) => find.descendant(of: find.byKey(_status), matching: find.text(text));

AppSelectableTile _tile(WidgetTester tester, Key key) => tester.widget<AppSelectableTile>(find.byKey(key));

bool _isEnabled(WidgetTester tester, Key key) {
  final button = find.descendant(
    of: find.byKey(key),
    matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
    matchRoot: true,
  );
  return tester.widget<ButtonStyleButton>(button).enabled;
}

void _expectPendingRow(WidgetTester tester) {
  expect(find.byKey(_decision), findsOneWidget);
  expect(find.descendant(of: find.byKey(_decision), matching: find.text('João Silva')), findsOneWidget);
  expect(tester.widget<AttendanceStatusBadge>(find.byKey(_status)).status, AttendanceStatus.pending);
  expect(_inStatus(S.attendancePending), findsOneWidget);
  expect(find.byKey(_approve), findsOneWidget);
  expect(find.byKey(_reject), findsOneWidget);
  expect(find.byKey(_joaoTile), findsNothing);
}

void _expectRejectedRow(WidgetTester tester) {
  expect(find.byKey(_decision), findsOneWidget);
  expect(find.descendant(of: find.byKey(_decision), matching: find.text('João Silva')), findsOneWidget);
  expect(tester.widget<AttendanceStatusBadge>(find.byKey(_status)).status, AttendanceStatus.rejected);
  expect(_inStatus(S.attendanceRejected), findsOneWidget);
  expect(find.byKey(_approve), findsOneWidget);
  expect(find.byKey(_reject), findsNothing);
  expect(find.byKey(_joaoTile), findsNothing);
}

void main() {
  group('ActivityParticipants', () {
    // REQ-044: list of the meeting of 05/08 with "João Silva — pendente"
    testWidgets('should show the pending attendance with approve and reject when the member marked it', (tester) async {
      final repository = _repositoryWith(AttendanceStatus.pending);

      await _pump(tester, repository);

      expect(repository.ofActivityIds, [_activityId]);
      _expectPendingRow(tester);
      expect(find.descendant(of: find.byKey(_approve), matching: find.text(S.approve)), findsOneWidget);
      expect(find.descendant(of: find.byKey(_reject), matching: find.text(S.reject)), findsOneWidget);
      expect(find.byKey(_mariaTile), findsOneWidget);
      expect(find.text(S.participantsCounter(0, 2)), findsOneWidget);
    });

    // REQ-044: list of the meeting of 05/08 with "João Silva — pendente" and the board approves: 1 approved attendance,
    // 10 points in the ranking
    testWidgets('should approve the pending attendance and mark the member', (tester) async {
      final repository = _repositoryWith(AttendanceStatus.pending);
      final screen = await _pump(tester, repository);
      final rankingReads = screen.rankingReads;

      repository.activityAttendances = [_attendanceOfJoao(AttendanceStatus.approved)];
      await _tap(tester, _approve);

      expect(repository.approvedIds, [_attendanceId]);
      expect(repository.rejectCalls, 0);
      expect(repository.ofActivityCalls, 2);
      expect(screen.rankingReads, rankingReads + 1);
      expect(screen.approved, ['m-joao']);
      expect(find.byKey(_decision), findsNothing);
      expect(_tile(tester, _joaoTile).selected, isTrue);
      expect(find.text(S.participantsCounter(1, 2)), findsOneWidget);
    });

    // REQ-044: the board rejects there: 1 rejected attendance, 0 points
    testWidgets('should reject the pending attendance and show it as rejected', (tester) async {
      final repository = _repositoryWith(AttendanceStatus.pending);
      final screen = await _pump(tester, repository);

      repository.activityAttendances = [_attendanceOfJoao(AttendanceStatus.rejected)];
      await _tap(tester, _reject);

      expect(repository.rejectedIds, [_attendanceId]);
      expect(repository.approveCalls, 0);
      expect(_inStatus(S.attendanceRejected), findsOneWidget);
      expect(find.byKey(_approve), findsOneWidget);
      expect(find.byKey(_reject), findsNothing);
      expect(find.byKey(_joaoTile), findsNothing);
      expect(screen.approved, isEmpty);
      expect(find.text(S.participantsCounter(0, 2)), findsOneWidget);
    });

    // REQ-044: the board approves in the list an attendance that is no longer pending: nothing is marked and the list
    // is read again
    testWidgets('should show the already decided message when the attendance is no longer pending', (tester) async {
      final repository = _repositoryWith(AttendanceStatus.pending)
        ..approveResult = const Result<AttendanceApprovalError?>.success(AttendanceApprovalError.notPending);
      final screen = await _pump(tester, repository);

      repository.activityAttendances = [_attendanceOfJoao(AttendanceStatus.rejected)];
      await _tap(tester, _approve);

      expect(find.text(S.attendanceAlreadyDecided), findsOneWidget);
      expect(screen.approved, isEmpty);
      expect(repository.ofActivityCalls, 2);
      expect(_inStatus(S.attendanceRejected), findsOneWidget);
      expect(find.byKey(_approve), findsOneWidget);
      expect(find.text(S.participantsCounter(0, 2)), findsOneWidget);
    });

    // REQ-044: the approval in the list fails without connection: the attendance stays "pendente"
    testWidgets('should keep the attendance pending when approving fails', (tester) async {
      final repository = _repositoryWith(AttendanceStatus.pending)
        ..approveResult = const Result<AttendanceApprovalError?>.failure(NetworkFailure());
      final screen = await _pump(tester, repository);

      await _tap(tester, _approve);

      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(screen.approved, isEmpty);
      _expectPendingRow(tester);
      expect(_isEnabled(tester, _approve), isTrue);
      expect(_isEnabled(tester, _reject), isTrue);
    });

    // REQ-044: the board taps "Aprovar" twice on "João Silva — pendente": 1 approval
    testWidgets('should approve only once when tapped twice', (tester) async {
      final held = Completer<Result<AttendanceApprovalError?>>();
      final repository = _repositoryWith(AttendanceStatus.pending)..approveHeld = held;
      await _pump(tester, repository);

      await tester.tap(find.byKey(_approve));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(_approve), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));

      expect(repository.approveCalls, 1);
      expect(_isEnabled(tester, _approve), isFalse);
      expect(_isEnabled(tester, _reject), isFalse);
      expect(
        find.descendant(of: find.byKey(_approve), matching: find.byType(CircularProgressIndicator)),
        findsOneWidget,
      );

      held.complete(const Result<AttendanceApprovalError?>.success(null));
      await tester.pumpAndSettle();

      expect(repository.approveCalls, 1);
    });

    // REQ-044: while the activity is being saved, the board cannot decide "João Silva — pendente"
    testWidgets('should disable the decisions while the form is saving', (tester) async {
      final repository = _repositoryWith(AttendanceStatus.pending);

      await _pump(tester, repository, enabled: false);

      expect(_isEnabled(tester, _approve), isFalse);
      expect(_isEnabled(tester, _reject), isFalse);
    });

    // REQ-044: the attendances of the meeting cannot be read: the list keeps the checkboxes
    testWidgets('should keep the checkboxes when the attendances cannot be read', (tester) async {
      final loading = FakeAttendanceApprovalRepository()..ofActivityHeld = Completer<Result<List<Attendance>>>();
      final failing = FakeAttendanceApprovalRepository()
        ..ofActivityResult = const Result<List<Attendance>>.failure(NetworkFailure());

      for (final repository in [loading, failing]) {
        await _pump(tester, repository, marked: {'m-maria'}, settle: false);

        expect(repository.ofActivityCalls, 1);
        expect(_tile(tester, _joaoTile).selected, isFalse);
        expect(_tile(tester, _mariaTile).selected, isTrue);
        expect(find.byKey(_decision), findsNothing);
        expect(find.byKey(StateViewsKeys.errorView), findsNothing);

        await tester.pumpWidget(const SizedBox());
      }
    });

    // REQ-044: a new meeting has no attendance marked by anyone: nothing is read
    testWidgets('should not read attendances for a new activity', (tester) async {
      final repository = _repositoryWith(AttendanceStatus.pending);

      await _pump(tester, repository, activityId: null);

      expect(repository.ofActivityCalls, 0);
      expect(find.byKey(_joaoTile), findsOneWidget);
      expect(find.byKey(_mariaTile), findsOneWidget);
      expect(find.byKey(_decision), findsNothing);
    });

    // REQ-044: in the list of 05/08 only the "pendente" attendance asks for a decision: approved and absent members keep
    // the checkbox
    testWidgets('should show a checkbox for approved and absent members', (tester) async {
      await _pump(tester, _repositoryWith(AttendanceStatus.approved), marked: {'m-joao'});

      expect(_tile(tester, _joaoTile).selected, isTrue);
      expect(_tile(tester, _mariaTile).selected, isFalse);
      expect(find.byKey(_decision), findsNothing);
      expect(find.byKey(_approve), findsNothing);
      expect(find.byKey(_reject), findsNothing);
    });

    // REQ-046: João's attendance of 05/08 was rejected: the list shows it as "recusada" and lets the board approve it
    testWidgets('should show a rejected attendance with only approve', (tester) async {
      await _pump(tester, _repositoryWith(AttendanceStatus.rejected));

      _expectRejectedRow(tester);
      expect(find.descendant(of: find.byKey(_approve), matching: find.text(S.approve)), findsOneWidget);
      expect(_isEnabled(tester, _approve), isTrue);
      expect(find.text(S.participantsCounter(0, 2)), findsOneWidget);
    });

    // REQ-046: João appears in the photo of 05/08 and the board changes from "recusada" to "aprovada": 1 approved
    // attendance, 10 points in the ranking
    testWidgets('should approve a rejected attendance and mark the member', (tester) async {
      final repository = _repositoryWith(AttendanceStatus.rejected);
      final screen = await _pump(tester, repository);
      final rankingReads = screen.rankingReads;

      repository.activityAttendances = [_attendanceOfJoao(AttendanceStatus.approved)];
      await _tap(tester, _approve);

      expect(repository.approvedIds, [_attendanceId]);
      expect(repository.rejectCalls, 0);
      expect(repository.ofActivityCalls, 2);
      expect(screen.rankingReads, rankingReads + 1);
      expect(screen.approved, ['m-joao']);
      expect(find.byKey(_decision), findsNothing);
      expect(_tile(tester, _joaoTile).selected, isTrue);
      expect(find.text(S.participantsCounter(1, 2)), findsOneWidget);
    });

    // REQ-046: the board taps "Aprovar" twice on "João Silva — recusada": 1 approval
    testWidgets('should approve a rejected attendance only once when tapped twice', (tester) async {
      final held = Completer<Result<AttendanceApprovalError?>>();
      final repository = _repositoryWith(AttendanceStatus.rejected)..approveHeld = held;
      await _pump(tester, repository);

      await tester.tap(find.byKey(_approve));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.byKey(_approve), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 100));

      expect(repository.approveCalls, 1);
      expect(_isEnabled(tester, _approve), isFalse);
      expect(
        find.descendant(of: find.byKey(_approve), matching: find.byType(CircularProgressIndicator)),
        findsOneWidget,
      );

      held.complete(const Result<AttendanceApprovalError?>.success(null));
      await tester.pumpAndSettle();

      expect(repository.approveCalls, 1);
    });

    // REQ-046: the board approves "João Silva — recusada" without connection: the attendance stays "recusada"
    testWidgets('should keep the attendance rejected when approving it fails', (tester) async {
      final repository = _repositoryWith(AttendanceStatus.rejected)
        ..approveResult = const Result<AttendanceApprovalError?>.failure(NetworkFailure());
      final screen = await _pump(tester, repository);

      await _tap(tester, _approve);

      expect(repository.approveCalls, 1);
      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(screen.approved, isEmpty);
      _expectRejectedRow(tester);
      expect(_isEnabled(tester, _approve), isTrue);
    });

    // REQ-046: while the activity is being saved, the board cannot approve "João Silva — recusada"
    testWidgets('should disable approving a rejected attendance while the form is saving', (tester) async {
      final repository = _repositoryWith(AttendanceStatus.rejected);

      await _pump(tester, repository, enabled: false);

      expect(_isEnabled(tester, _approve), isFalse);
    });

    // REQ-045: João with a pending attendance on 05/08, the board tries to register with "mark all": 1 attendance of
    // João on 05/08
    testWidgets('should not mark a member with a pending attendance when marking all', (tester) async {
      await _pump(tester, _repositoryWith(AttendanceStatus.pending));

      await _tap(tester, ActivityFormKeys.markAllButton);

      expect(_tile(tester, _mariaTile).selected, isTrue);
      expect(find.text(S.participantsCounter(1, 2)), findsOneWidget);
      _expectPendingRow(tester);
    });

    // REQ-045: the attendances cannot be read or the activity is new: "mark all" marks every member
    testWidgets('should mark every member when the attendances cannot be read', (tester) async {
      final loading = FakeAttendanceApprovalRepository()..ofActivityHeld = Completer<Result<List<Attendance>>>();
      final failing = FakeAttendanceApprovalRepository()
        ..ofActivityResult = const Result<List<Attendance>>.failure(NetworkFailure());
      final unread = FakeAttendanceApprovalRepository();

      for (final (repository, activityId) in [(loading, _activityId), (failing, _activityId), (unread, null)]) {
        await _pump(tester, repository, activityId: activityId, settle: false);

        await tester.tap(find.byKey(ActivityFormKeys.markAllButton));
        await _pumpFrames(tester);

        expect(_tile(tester, _joaoTile).selected, isTrue);
        expect(_tile(tester, _mariaTile).selected, isTrue);
        expect(find.text(S.participantsCounter(2, 2)), findsOneWidget);

        await tester.pumpWidget(const SizedBox());
      }
    });
  });
}
