import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/celebration_burst.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/pages/pending_approvals_page.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/widgets/queue_cleared_celebration.dart';
import 'package:tekton_core/tekton_core.dart' show SuccessCheck;
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';

import '../../../helpers/approval_celebration_helpers.dart';
import '../../../helpers/attendance_approval_fakes.dart';
import '../../../helpers/membership_decision_fakes.dart';
import '../../../helpers/pending_attendance_fixtures.dart';
import '../../../helpers/pump_app.dart';

/// Tall enough for the list to build every card of the large scenarios.
const _tallScreen = Size(360, 4000);

const _lastAttendanceId = 'att-last';

final _carlos = MembershipRequest(
  id: 'r1',
  clubId: 'c1',
  fullName: 'Carlos Pereira',
  whatsApp: '69999990004',
  status: MembershipRequestStatus.pending,
  createdAt: DateTime(2026, 12, 3, 20),
  clubName: 'Lions Clube de Ji-Paraná',
);

final _approveLast = PendingApprovalsKeys.attendanceApprove(_lastAttendanceId);
final _rejectLast = PendingApprovalsKeys.attendanceReject(_lastAttendanceId);
final _approveAllMeeting = PendingApprovalsKeys.approveAll(meeting.id);

/// "Tudo em dia!" on the screen.
Finder get _allCaughtUp => find.byKey(PendingApprovalsKeys.allCaughtUp);

/// The one pending attendance of the 05/08 meeting.
List<PendingAttendance> _lastAttendance() => [pendingAttendanceOf(_lastAttendanceId, activity: meeting)];

FakeAttendanceApprovalRepository _attendancesWith(List<PendingAttendance> pending) =>
    FakeAttendanceApprovalRepository()..pendingAttendances = pending;

FakeMembershipDecisionRepository _requestsWith(List<MembershipRequest> requests) =>
    FakeMembershipDecisionRepository()..pendingResult = Result.success(requests);

ProviderContainer _containerOf(
  FakeAttendanceApprovalRepository attendances,
  FakeMembershipDecisionRepository requests,
) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    membershipDecisionRepositoryProvider.overrideWithValue(requests),
    attendanceApprovalRepositoryProvider.overrideWithValue(attendances),
    activityPollProvider.overrideWith((ref, _) async => null),
    pollResultProvider.overrideWith((ref, _) async => const PollResult(days: [], entries: [])),
  ],
);

Future<void> _pumpPage(
  WidgetTester tester, {
  FakeAttendanceApprovalRepository? attendances,
  FakeMembershipDecisionRepository? requests,
  Size size = const Size(360, 780),
}) async {
  await pumpApp(
    tester,
    const PendingApprovalsPage(),
    size: size,
    container: _containerOf(
      attendances ?? FakeAttendanceApprovalRepository(),
      requests ?? FakeMembershipDecisionRepository(),
    ),
  );
  await tester.pumpAndSettle();
}

/// Turns "reduce motion" on for the rest of the test.
void _reduceMotion(WidgetTester tester) {
  tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

void _expectCelebratedOnce() {
  expect(_allCaughtUp, findsOneWidget);
  expect(find.text(S.allCaughtUp), findsOneWidget);
  // The celebration takes the place of the empty message.
  expect(find.text(S.noPendingApprovals), findsNothing);
  expect(find.byType(EmptyView), findsNothing);
}

void _expectNoCelebration() {
  expect(_allCaughtUp, findsNothing);
  expect(find.text(S.allCaughtUp), findsNothing);
  expect(find.byType(QueueClearedCelebration), findsNothing);
}

const _presidentPane = Key('test-president-pane');
const _secretaryPane = Key('test-secretary-pane');

/// The president and the secretary, each with the pending approvals open on their own device.
Future<void> _pumpTwoBoardMembers(
  WidgetTester tester, {
  required ProviderContainer president,
  required ProviderContainer secretary,
}) async {
  tester.view.physicalSize = const Size(720, 780);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(president.dispose);
  addTearDown(secretary.dispose);

  await tester.pumpWidget(
    MaterialApp(
      theme: LionsTheme.light,
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Row(
        children: [
          Expanded(
            child: UncontrolledProviderScope(
              key: _presidentPane,
              container: president,
              child: const PendingApprovalsPage(),
            ),
          ),
          Expanded(
            child: UncontrolledProviderScope(
              key: _secretaryPane,
              container: secretary,
              child: const PendingApprovalsPage(),
            ),
          ),
        ],
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Finder _inPane(Key pane, Finder finder) => find.descendant(of: find.byKey(pane), matching: finder);

void main() {
  group('QueueClearedCelebration', () {
    // REQ-084: the celebration reads "Tudo em dia!"
    test('should write the celebration as "Tudo em dia!"', () {
      expect(S.allCaughtUp, 'Tudo em dia!');
    });

    // REQ-084: 1 pending attendance and 0 requests, the board approves: 1 "Tudo em dia!"
    testWidgets('should celebrate once when the board approves the only pending attendance', (tester) async {
      final attendances = _attendancesWith(_lastAttendance());
      await _pumpPage(tester, attendances: attendances);

      attendances.pendingAttendances = [];
      await tester.tap(find.byKey(_approveLast));
      await tester.pumpAndSettle();

      expect(attendances.approvedIds, [_lastAttendanceId]);
      _expectCelebratedOnce();
    });

    // REQ-084: 25 pending attendances, the board taps "Aprovar todas": 1 "Tudo em dia!"
    testWidgets('should celebrate once when the board approves all 25 pending attendances', (tester) async {
      final attendances = _attendancesWith(pendingAttendancesOf(meeting, 25));
      await _pumpPage(tester, attendances: attendances, size: _tallScreen);

      attendances.pendingAttendances = [];
      await tester.tap(find.byKey(_approveAllMeeting));
      await tester.pumpAndSettle();

      expect(attendances.approvedActivityIds, [meeting.id]);
      _expectCelebratedOnce();
    });

    // REQ-084: 1 pending attendance and 0 requests, the board rejects: 1 "Tudo em dia!"
    testWidgets('should celebrate once when the board rejects the only pending attendance', (tester) async {
      final attendances = _attendancesWith(_lastAttendance());
      await _pumpPage(tester, attendances: attendances);

      attendances.pendingAttendances = [];
      await tester.tap(find.byKey(_rejectLast));
      await tester.pumpAndSettle();

      expect(attendances.rejectedIds, [_lastAttendanceId]);
      _expectCelebratedOnce();
    });

    // REQ-084: 0 pending attendances and 1 membership request, the board approves the request: 1 "Tudo em dia!"
    testWidgets('should celebrate once when the board approves the only membership request', (tester) async {
      final requests = _requestsWith([_carlos]);
      await _pumpPage(tester, requests: requests);

      requests.pendingResult = const Result.success(<MembershipRequest>[]);
      await tester.tap(find.byKey(PendingApprovalsKeys.approve('r1')));
      await tester.pumpAndSettle();

      expect(requests.approved, ['r1']);
      _expectCelebratedOnce();
    });

    // REQ-084: rejecting the last membership request also clears the list: 1 "Tudo em dia!"
    testWidgets('should celebrate once when the board rejects the only membership request', (tester) async {
      final requests = _requestsWith([_carlos]);
      await _pumpPage(tester, requests: requests);

      requests.pendingResult = const Result.success(<MembershipRequest>[]);
      await tester.tap(find.byKey(PendingApprovalsKeys.reject('r1')));
      await tester.pumpAndSettle();

      expect(requests.rejected, ['r1']);
      _expectCelebratedOnce();
    });

    // REQ-084: 1 pending attendance and 1 membership request, the board approves the attendance: 0 celebrations
    testWidgets('should not celebrate while a membership request is still pending', (tester) async {
      final attendances = _attendancesWith(_lastAttendance());
      final requests = _requestsWith([_carlos]);
      await _pumpPage(tester, attendances: attendances, requests: requests, size: _tallScreen);

      attendances.pendingAttendances = [];
      await tester.tap(find.byKey(_approveLast));
      await tester.pumpAndSettle();

      expect(attendances.approvedIds, [_lastAttendanceId]);
      _expectNoCelebration();
      expect(find.byKey(PendingApprovalsKeys.request('r1')), findsOneWidget);
    });

    // REQ-084: the board opens the pending approvals already empty: 0 celebrations
    testWidgets('should not celebrate when the list is already empty on opening', (tester) async {
      await _pumpPage(tester);

      _expectNoCelebration();
      expect(find.byType(EmptyView), findsOneWidget);
      expect(find.text(S.noPendingApprovals), findsOneWidget);
    });

    // REQ-084: the board cancels the activity of the last 5 pending attendances: 0 celebrations
    testWidgets('should not celebrate when the last pending attendances leave because the activity was canceled', (
      tester,
    ) async {
      final date = DateTime(2026, 8, 12);
      final open = activityOn('act-1208', 'Reunião de 12 de agosto', date);
      final canceled = activityOn(open.id, open.name, date, canceledAt: DateTime(2026, 8, 13));
      final attendances = _attendancesWith(pendingAttendancesOf(open, 5));
      await _pumpPage(tester, attendances: attendances);
      expect(find.byKey(PendingApprovalsKeys.attendanceGroup(open.id)), findsOneWidget);

      attendances.pendingAttendances = pendingAttendancesOf(canceled, 5);
      ProviderScope.containerOf(tester.element(find.byType(PendingApprovalsPage))).invalidate(pendingApprovalsProvider);
      await tester.pumpAndSettle();

      expect(find.byKey(PendingApprovalsKeys.attendanceGroup(open.id)), findsNothing);
      _expectNoCelebration();
      expect(find.text(S.noPendingApprovals), findsOneWidget);
    });

    // REQ-084: the president approves the last pending approval while the secretary has the list open:
    // 1 "Tudo em dia!" for the president, 0 for the secretary
    testWidgets('should celebrate only for the board member who decided the last pending approval', (tester) async {
      final attendances = _attendancesWith(_lastAttendance());
      final requests = FakeMembershipDecisionRepository();
      final president = _containerOf(attendances, requests);
      final secretary = _containerOf(attendances, requests);
      await _pumpTwoBoardMembers(tester, president: president, secretary: secretary);
      expect(_inPane(_secretaryPane, find.byKey(PendingApprovalsKeys.attendance(_lastAttendanceId))), findsOneWidget);

      attendances.pendingAttendances = [];
      await tester.tap(_inPane(_presidentPane, find.byKey(_approveLast)));
      await tester.pumpAndSettle();
      // The secretary's list is read again (pull to refresh, reopening the screen).
      secretary.invalidate(pendingApprovalsProvider);
      await tester.pumpAndSettle();

      expect(attendances.approvedIds, [_lastAttendanceId]);
      expect(_inPane(_presidentPane, find.text(S.allCaughtUp)), findsOneWidget);
      expect(_inPane(_secretaryPane, find.text(S.allCaughtUp)), findsNothing);
      expect(_inPane(_secretaryPane, find.byKey(PendingApprovalsKeys.allCaughtUp)), findsNothing);
      expect(_inPane(_secretaryPane, find.text(S.noPendingApprovals)), findsOneWidget);
      expect(find.text(S.allCaughtUp), findsOneWidget);
    });

    // REQ-084: the secretary taps the last attendance the president already decided: 0 celebrations for the secretary
    testWidgets('should not celebrate when the last attendance was already decided by someone else', (tester) async {
      final attendances = _attendancesWith(_lastAttendance())
        ..approveResult = const Result<AttendanceApprovalError?>.success(AttendanceApprovalError.notPending);
      await _pumpPage(tester, attendances: attendances);

      attendances.pendingAttendances = [];
      await tester.tap(find.byKey(_approveLast));
      await tester.pumpAndSettle();

      expect(find.text(S.attendanceAlreadyDecided), findsOneWidget);
      _expectNoCelebration();
      expect(find.text(S.noPendingApprovals), findsOneWidget);
    });

    // REQ-084: the decision fails: nothing leaves the list and nothing is celebrated
    testWidgets('should not celebrate when the decision on the last attendance fails', (tester) async {
      final attendances = _attendancesWith(_lastAttendance())
        ..approveResult = const Result<AttendanceApprovalError?>.failure(NetworkFailure());
      await _pumpPage(tester, attendances: attendances);

      await tester.tap(find.byKey(_approveLast));
      await tester.pumpAndSettle();

      _expectNoCelebration();
      expect(find.byKey(PendingApprovalsKeys.attendance(_lastAttendanceId)), findsOneWidget);
    });

    // REQ-084: "reduce motion" on, the board approves the last: "Tudo em dia!" still, 0 confetti
    testWidgets('should show "Tudo em dia!" still, with the check drawn and no confetti, with reduce motion on', (
      tester,
    ) async {
      _reduceMotion(tester);
      final attendances = _attendancesWith(_lastAttendance());
      await _pumpPage(tester, attendances: attendances);

      attendances.pendingAttendances = [];
      await tester.tap(find.byKey(_approveLast));
      // Frame by frame: the confetti never shows up.
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(celebrationParticles, findsNothing);
      }
      await tester.pumpAndSettle();

      _expectCelebratedOnce();
      expect(find.descendant(of: _allCaughtUp, matching: find.byType(SuccessCheck)), findsOneWidget);
      expect(celebrationParticles, findsNothing);
      // Nothing left to animate: the check is already drawn and the phrase is still.
      expect(tester.hasRunningAnimations, isFalse);
    });

    // REQ-084: the board approves the last: 1 "Tudo em dia!", 1 check mark, 1 vibration
    testWidgets('should show "Tudo em dia!" with 1 check mark, the confetti and 1 vibration at the end', (
      tester,
    ) async {
      final vibrations = recordVibrations(tester);
      final attendances = _attendancesWith(_lastAttendance());
      await _pumpPage(tester, attendances: attendances);

      attendances.pendingAttendances = [];
      await tester.tap(find.byKey(_approveLast));
      // The tap's own light vibration belongs to the decision, not to the celebration.
      await tester.pump();
      final beforeCelebration = vibrations();

      var elapsed = Duration.zero;
      while (_allCaughtUp.evaluate().isEmpty && elapsed < const Duration(seconds: 2)) {
        await tester.pump(const Duration(milliseconds: 16));
        elapsed += const Duration(milliseconds: 16);
      }
      expect(_allCaughtUp, findsOneWidget);
      // The check is still being drawn: no vibration yet.
      expect(vibrations() - beforeCelebration, 0);
      expect(find.descendant(of: _allCaughtUp, matching: find.byType(CelebrationBurst)), findsOneWidget);

      await tester.pumpAndSettle();

      _expectCelebratedOnce();
      expect(find.byType(SuccessCheck), findsOneWidget);
      expect(find.descendant(of: _allCaughtUp, matching: find.byType(SuccessCheck)), findsOneWidget);
      expect(vibrations() - beforeCelebration, 1);
    });
  });
}
