import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/ranking/presentation/providers/ranking_providers.dart';
import 'package:lions_club_points/features/ranking/domain/entities/ranking.dart';
import 'package:lions_club_points/features/club/domain/entities/year_status.dart';
import 'package:lions_club_points/features/attendance/presentation/attendance_approval_error_label.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance_approval_error.dart';
import 'package:lions_club_points/core/domain/lions_year.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/ui/state_views.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/activities/domain/entities/activity.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/pages/pending_approvals_page.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance, SuccessCheck;
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';

import '../../../helpers/attendance_approval_fakes.dart';
import '../../../helpers/membership_decision_fakes.dart';
import '../../../helpers/pending_attendance_fixtures.dart';
import '../../../helpers/pump_app.dart';
import '../../../helpers/pump_ambient.dart';

const _clubName = 'Lions Clube de Ji-Paraná';

final _carlos = MembershipRequest(
  id: 'r1',
  clubId: 'c1',
  fullName: 'Carlos Pereira',
  whatsApp: '69999990004',
  status: MembershipRequestStatus.pending,
  createdAt: DateTime(2026, 12, 3, 20),
  clubName: _clubName,
);

final _joao = MembershipRequest(
  id: 'r2',
  clubId: 'c1',
  fullName: 'João Silva',
  whatsApp: '69999990001',
  status: MembershipRequestStatus.pending,
  createdAt: DateTime(2026, 12, 3, 21),
  clubName: _clubName,
);

FakeMembershipDecisionRepository _repositoryWith(List<MembershipRequest> requests) =>
    FakeMembershipDecisionRepository()..pendingResult = Result.success(requests);

Future<void> _pumpPage(
  WidgetTester tester,
  FakeMembershipDecisionRepository repository, {
  bool settle = true,
  FakeAttendanceApprovalRepository? attendances,
  Size size = const Size(360, 780),
}) async {
  await pumpApp(
    tester,
    const PendingApprovalsPage(),
    size: size,
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        membershipDecisionRepositoryProvider.overrideWithValue(repository),
        attendanceApprovalRepositoryProvider.overrideWithValue(attendances ?? FakeAttendanceApprovalRepository()),
        activityPollProvider.overrideWith((ref, _) async => null),
        pollResultProvider.overrideWith((ref, _) async => const PollResult(days: [], entries: [])),
      ],
    ),
  );
  if (settle) await pumpAmbient(tester);
}

/// Tall enough for the list to build every card of the large scenarios, below the count card on top.
const _tallScreen = Size(360, 6400);

FakeAttendanceApprovalRepository _attendancesWith(List<PendingAttendance> pending) =>
    FakeAttendanceApprovalRepository()..pendingAttendances = pending;

/// 25 pending attendances of the meeting and 8 of the campaign, the newest activity first.
FakeAttendanceApprovalRepository _meetingAndCampaign() =>
    _attendancesWith([...pendingAttendancesOf(campaign, 8), ...pendingAttendancesOf(meeting, 25)]);

double _top(WidgetTester tester, Key key) => tester.getTopLeft(find.byKey(key)).dy;

void _expectAttendancesInGroup(Activity activity, int count) {
  for (final item in pendingAttendancesOf(activity, count)) {
    expect(
      find.descendant(
        of: find.byKey(PendingApprovalsKeys.attendanceGroup(activity.id)),
        matching: find.byKey(PendingApprovalsKeys.attendance(item.attendance.id)),
      ),
      findsOneWidget,
    );
  }
}

Finder _inCard(String requestId, String text) =>
    find.descendant(of: find.byKey(PendingApprovalsKeys.request(requestId)), matching: find.text(text));

bool _isEnabled(WidgetTester tester, Key key) {
  final button = find.descendant(
    of: find.byKey(key),
    matching: find.byWidgetPredicate((widget) => widget is ButtonStyleButton),
    matchRoot: true,
  );
  return tester.widget<ButtonStyleButton>(button).enabled;
}

/// Taps without settling: while a decision is held, the screen may keep animating.
Future<void> _tapAndPump(WidgetTester tester, Key key) async {
  await tester.tap(find.byKey(key), warnIfMissed: false);
  await tester.pump(const Duration(milliseconds: 100));
}

const _joaoAttendanceId = 'att-joao';

/// The 25 pending attendances of the 05/08 meeting, João's first.
List<PendingAttendance> _meetingWithJoao() => [
  pendingAttendanceOf(_joaoAttendanceId, activity: meeting, member: memberNamed('m-joao', 'João', 'Souza')),
  ...pendingAttendancesOf(meeting, 24),
];

/// Pumps frames without settling, so that a running progress indicator does not hang the test.
Future<void> _pumpFrames(WidgetTester tester) async {
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

final _approveAllMeeting = PendingApprovalsKeys.approveAll(meeting.id);
final _approveJoao = PendingApprovalsKeys.attendanceApprove(_joaoAttendanceId);
final _rejectJoao = PendingApprovalsKeys.attendanceReject(_joaoAttendanceId);

void main() {
  group('PendingApprovalsPage', () {
    // REQ-037: request from "Carlos Pereira", (69) 99999-0004: the board sees 1 request with name, Club and WhatsApp
    testWidgets('should show name, club and WhatsApp when one request is pending', (tester) async {
      await _pumpPage(tester, _repositoryWith([_carlos]));

      expect(find.text(S.pendingApprovalsTitle), findsOneWidget);
      expect(find.text(S.membershipRequestsSection.toUpperCase()), findsOneWidget);
      expect(find.byKey(PendingApprovalsKeys.request('r1')), findsOneWidget);
      expect(_inCard('r1', 'Carlos Pereira'), findsOneWidget);
      expect(_inCard('r1', _clubName), findsOneWidget);
      expect(_inCard('r1', S.whatsAppOf(Fmt.phone('69999990004'))), findsOneWidget);
      expect(_inCard('r1', S.approve), findsOneWidget);
      expect(_inCard('r1', S.reject), findsOneWidget);
    });

    // REQ-037: Carlos chose the wrong club and the board rejects: request rejected, 0 Members created
    testWidgets('should reject and remove the item when Recusar is tapped', (tester) async {
      final repository = _repositoryWith([_carlos]);
      await _pumpPage(tester, repository);

      repository.pendingResult = const Result.success(<MembershipRequest>[]);
      await tester.tap(find.byKey(PendingApprovalsKeys.reject('r1')));
      await pumpAmbient(tester);

      expect(repository.rejected, ['r1']);
      expect(repository.approved, isEmpty);
      expect(find.byKey(PendingApprovalsKeys.request('r1')), findsNothing);
      // REQ-084: the board decided the last pending approval, so it reads "Tudo em dia!" instead of the empty message
      expect(find.text(S.allCaughtUp), findsOneWidget);
      expect(find.text(S.noPendingApprovals), findsNothing);
    });

    // REQ-037: the board approves the request from "João Silva": 1 Member created
    testWidgets('should approve and remove the item when Aprovar is tapped', (tester) async {
      final repository = _repositoryWith([_joao]);
      await _pumpPage(tester, repository);

      repository.pendingResult = const Result.success(<MembershipRequest>[]);
      await tester.tap(find.byKey(PendingApprovalsKeys.approve('r2')));
      await pumpAmbient(tester);

      expect(repository.approved, ['r2']);
      expect(repository.rejected, isEmpty);
      expect(find.byKey(PendingApprovalsKeys.request('r2')), findsNothing);
    });

    testWidgets('should keep oldest first when two requests are pending', (tester) async {
      await _pumpPage(tester, _repositoryWith([_carlos, _joao]));

      expect(find.byKey(PendingApprovalsKeys.list), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(PendingApprovalsKeys.request('r1'))).dy,
        lessThan(tester.getTopLeft(find.byKey(PendingApprovalsKeys.request('r2'))).dy),
      );
    });

    testWidgets('should show empty message when there are no requests', (tester) async {
      await _pumpPage(tester, FakeMembershipDecisionRepository());

      expect(find.byKey(StateViewsKeys.emptyView), findsOneWidget);
      expect(find.text(S.noPendingApprovals), findsOneWidget);
      expect(S.noPendingApprovals, 'Nenhuma aprovação pendente.');
    });

    testWidgets('should show loading while the list is loading', (tester) async {
      await _pumpPage(tester, FakeMembershipDecisionRepository(), settle: false);

      expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);

      await pumpAmbient(tester);
    });

    testWidgets('should show error with retry when loading fails', (tester) async {
      final repository = FakeMembershipDecisionRepository()..pendingResult = const Result.failure(NetworkFailure());
      await _pumpPage(tester, repository);

      expect(find.byKey(StateViewsKeys.errorView), findsOneWidget);
      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(find.text(S.tryAgain), findsOneWidget);

      repository.pendingResult = Result.success([_carlos]);
      await tester.tap(find.byKey(StateViewsKeys.retry));
      await pumpAmbient(tester);

      expect(find.byKey(PendingApprovalsKeys.request('r1')), findsOneWidget);
    });

    testWidgets('should call approve once when Aprovar is tapped twice', (tester) async {
      final held = Completer<Result<MembershipDecisionOutcome>>();
      final repository = _repositoryWith([_joao])..held = held;
      await _pumpPage(tester, repository);

      await _tapAndPump(tester, PendingApprovalsKeys.approve('r2'));
      await _tapAndPump(tester, PendingApprovalsKeys.approve('r2'));

      expect(repository.approved, ['r2']);
      expect(_isEnabled(tester, PendingApprovalsKeys.approve('r2')), isFalse);
      expect(_isEnabled(tester, PendingApprovalsKeys.reject('r2')), isFalse);

      held.complete(const Result.success(MembershipDecisionOutcome.decided));
      await pumpAmbient(tester);

      expect(repository.approved, ['r2']);
      expect(_isEnabled(tester, PendingApprovalsKeys.approve('r2')), isTrue);
    });

    testWidgets('should block other buttons while a decision is running', (tester) async {
      final held = Completer<Result<MembershipDecisionOutcome>>();
      final repository = _repositoryWith([_carlos, _joao])..held = held;
      await _pumpPage(tester, repository);

      await _tapAndPump(tester, PendingApprovalsKeys.approve('r1'));
      await _tapAndPump(tester, PendingApprovalsKeys.reject('r1'));
      await _tapAndPump(tester, PendingApprovalsKeys.approve('r2'));
      await _tapAndPump(tester, PendingApprovalsKeys.reject('r2'));

      expect(repository.approved, ['r1']);
      expect(repository.rejected, isEmpty);
      expect(_isEnabled(tester, PendingApprovalsKeys.reject('r1')), isFalse);
      expect(_isEnabled(tester, PendingApprovalsKeys.approve('r2')), isFalse);
      expect(_isEnabled(tester, PendingApprovalsKeys.reject('r2')), isFalse);

      held.complete(const Result.success(MembershipDecisionOutcome.decided));
      await pumpAmbient(tester);
    });

    testWidgets('should show already decided message and reload when decision was already made', (tester) async {
      final repository = _repositoryWith([_carlos])
        ..decisionResult = const Result.success(MembershipDecisionOutcome.alreadyDecided);
      await _pumpPage(tester, repository);

      repository.pendingResult = const Result.success(<MembershipRequest>[]);
      await tester.tap(find.byKey(PendingApprovalsKeys.approve('r1')));
      await pumpAmbient(tester);

      expect(find.text(S.membershipRequestAlreadyDecided), findsOneWidget);
      expect(find.byKey(PendingApprovalsKeys.request('r1')), findsNothing);
      expect(find.text(S.noPendingApprovals), findsOneWidget);
    });

    testWidgets('should show failure message and keep the item when decision fails', (tester) async {
      final repository = _repositoryWith([_carlos])..decisionResult = const Result.failure(NetworkFailure());
      await _pumpPage(tester, repository);

      await tester.tap(find.byKey(PendingApprovalsKeys.approve('r1')));
      await pumpAmbient(tester);

      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(find.byKey(PendingApprovalsKeys.request('r1')), findsOneWidget);
      expect(_isEnabled(tester, PendingApprovalsKeys.approve('r1')), isTrue);
      expect(_isEnabled(tester, PendingApprovalsKeys.reject('r1')), isTrue);
    });

    testWidgets('should show permission message when decision is denied', (tester) async {
      final repository = _repositoryWith([_carlos])..decisionResult = const Result.failure(PermissionDenied());
      await _pumpPage(tester, repository);

      await tester.tap(find.byKey(PendingApprovalsKeys.reject('r1')));
      await pumpAmbient(tester);

      expect(find.text('Você não tem permissão para fazer isso.'), findsOneWidget);
      expect(find.byKey(PendingApprovalsKeys.request('r1')), findsOneWidget);
    });

    testWidgets('should show blocked message when club is blocked', (tester) async {
      final repository = _repositoryWith([_carlos])..decisionResult = const Result.failure(ClubBlocked());
      await _pumpPage(tester, repository);

      await tester.tap(find.byKey(PendingApprovalsKeys.approve('r1')));
      await pumpAmbient(tester);

      expect(find.text('Este clube está bloqueado. Fale com o administrador da plataforma.'), findsOneWidget);
      expect(find.byKey(PendingApprovalsKeys.request('r1')), findsOneWidget);
    });

    // REQ-034: 25 pending of the 05/08 meeting and 8 of the 09/08 campaign: 1st "Reunião de 5 de agosto (25)",
    // 2nd "Campanha de 9 de agosto (8)"
    testWidgets(
      'should show attendance groups oldest first with the count when two activities have pending attendances',
      (
        tester,
      ) async {
        await _pumpPage(
          tester,
          FakeMembershipDecisionRepository(),
          attendances: _meetingAndCampaign(),
          size: _tallScreen,
        );

        final meetingTitle = PendingApprovalsKeys.attendanceGroupTitle(meeting.id);
        final campaignTitle = PendingApprovalsKeys.attendanceGroupTitle(campaign.id);
        expect(tester.widget<Text>(find.byKey(meetingTitle)).data, 'Reunião de 5 de agosto (25)');
        expect(tester.widget<Text>(find.byKey(campaignTitle)).data, 'Campanha de 9 de agosto (8)');
        expect(S.pendingAttendanceGroup(meeting.name, 25), 'Reunião de 5 de agosto (25)');
        expect(_top(tester, meetingTitle), lessThan(_top(tester, campaignTitle)));
        _expectAttendancesInGroup(meeting, 25);
        _expectAttendancesInGroup(campaign, 8);
      },
    );

    // REQ-034: 2 membership requests, of 01/12 and 03/12, plus the groups above: 2 requests after the groups, the
    // 01/12 one first
    testWidgets('should show membership requests after the groups, oldest first', (tester) async {
      final repository = _repositoryWith([
        requestCreatedAt('r-0312', DateTime(2026, 12, 3)),
        requestCreatedAt('r-0112', DateTime(2026, 12, 1)),
      ]);
      await _pumpPage(tester, repository, attendances: _meetingAndCampaign(), size: _tallScreen);

      final requestsHeader = find.text(S.membershipRequestsSection.toUpperCase());
      final lastGroup = find.byKey(PendingApprovalsKeys.attendanceGroup(campaign.id));
      expect(requestsHeader, findsOneWidget);
      expect(tester.getTopLeft(requestsHeader).dy, greaterThanOrEqualTo(tester.getBottomLeft(lastGroup).dy));
      expect(
        _top(tester, PendingApprovalsKeys.attendanceGroup(campaign.id)),
        lessThan(_top(tester, PendingApprovalsKeys.request('r-0112'))),
      );
      expect(
        _top(tester, PendingApprovalsKeys.request('r-0112')),
        lessThan(_top(tester, PendingApprovalsKeys.request('r-0312'))),
      );
    });

    // REQ-034: nothing pending: 0 items, "Nenhuma aprovação pendente."
    testWidgets('should show empty message and no items when nothing is pending', (tester) async {
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: FakeAttendanceApprovalRepository());

      expect(find.byType(EmptyView), findsOneWidget);
      expect(find.text(S.noPendingApprovals), findsOneWidget);
      expect(find.byKey(PendingApprovalsKeys.list), findsNothing);
      expect(find.byKey(PendingApprovalsKeys.attendanceGroup(meeting.id)), findsNothing);
      expect(find.byType(Card), findsNothing);
    });

    testWidgets('should show member name and day in each pending attendance', (tester) async {
      final joao = pendingAttendanceOf('a-joao', activity: meeting, member: memberNamed('m-joao', 'João'));
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: _attendancesWith([joao]));

      final row = find.byKey(PendingApprovalsKeys.attendance('a-joao'));
      expect(find.descendant(of: row, matching: find.text('João Silva')), findsOneWidget);
      expect(find.descendant(of: row, matching: find.text('05/08')), findsOneWidget);
    });

    testWidgets('should hide the requests header when only attendances are pending', (tester) async {
      await _pumpPage(
        tester,
        FakeMembershipDecisionRepository(),
        attendances: _attendancesWith(pendingAttendancesOf(meeting, 1)),
      );

      expect(find.text(S.attendancesSection.toUpperCase()), findsOneWidget);
      expect(S.attendancesSection.toUpperCase(), 'PRESENÇAS');
      expect(find.text(S.membershipRequestsSection.toUpperCase()), findsNothing);
    });

    testWidgets('should hide the attendances header when only requests are pending', (tester) async {
      await _pumpPage(tester, _repositoryWith([_carlos]));

      expect(find.text(S.membershipRequestsSection.toUpperCase()), findsOneWidget);
      expect(find.text(S.attendancesSection.toUpperCase()), findsNothing);
    });

    testWidgets('should show loading while pending attendances are loading', (tester) async {
      final held = Completer<Result<List<PendingAttendance>>>();
      final attendances = FakeAttendanceApprovalRepository()..pendingHeld = held;
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, settle: false);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(AsyncViewKeys.loading), findsOneWidget);

      held.complete(const Result.success(<PendingAttendance>[]));
      await pumpAmbient(tester);
    });

    testWidgets('should show error with retry when pending attendances fail to load', (tester) async {
      final attendances = FakeAttendanceApprovalRepository()..pendingResult = const Result.failure(NetworkFailure());
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances);

      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(find.text(S.tryAgain), findsOneWidget);
      expect(attendances.pendingCalls, 1);

      attendances
        ..pendingResult = null
        ..pendingAttendances = pendingAttendancesOf(meeting, 1);
      await tester.tap(find.byKey(StateViewsKeys.retry));
      await pumpAmbient(tester);

      expect(attendances.pendingCalls, 2);
      expect(find.byKey(PendingApprovalsKeys.attendanceGroup(meeting.id)), findsOneWidget);
    });

    testWidgets('should reload pending attendances when a membership request is decided', (tester) async {
      final repository = _repositoryWith([_joao]);
      final attendances = _attendancesWith(pendingAttendancesOf(meeting, 1));
      await _pumpPage(tester, repository, attendances: attendances, size: _tallScreen);
      expect(attendances.pendingCalls, 1);

      repository.pendingResult = const Result.success(<MembershipRequest>[]);
      await tester.tap(find.byKey(PendingApprovalsKeys.approve('r2')));
      await pumpAmbient(tester);

      expect(attendances.pendingCalls, 2);
      expect(find.byKey(PendingApprovalsKeys.request('r2')), findsNothing);
      expect(find.byKey(PendingApprovalsKeys.attendanceGroup(meeting.id)), findsOneWidget);
    });

    testWidgets('should wrap each attendance group in a staggered entrance', (tester) async {
      await _pumpPage(
        tester,
        FakeMembershipDecisionRepository(),
        attendances: _meetingAndCampaign(),
        size: _tallScreen,
      );

      for (final activity in [meeting, campaign]) {
        expect(
          find.ancestor(
            of: find.byKey(PendingApprovalsKeys.attendanceGroup(activity.id)),
            matching: find.byType(StaggeredEntrance),
          ),
          findsOneWidget,
        );
      }
    });
    // REQ-035: 25 pending of the 05/08 meeting and the board taps "Aprovar todas": 25 approved, 0 pending of 05/08
    testWidgets('should approve all attendances of the activity when tapping approve all', (tester) async {
      final attendances = _meetingAndCampaign();
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);
      expect(
        find.descendant(of: find.byKey(_approveAllMeeting), matching: find.text(S.approveAll)),
        findsOneWidget,
      );
      expect(S.approveAll, 'Aprovar todas');

      attendances.pendingAttendances = pendingAttendancesOf(campaign, 8);
      await tester.tap(find.byKey(_approveAllMeeting));
      await pumpAmbient(tester);

      expect(attendances.approvedActivityIds, [meeting.id]);
      expect(attendances.approveCalls, 0);
      expect(attendances.pendingCalls, 2);
      expect(find.byKey(PendingApprovalsKeys.attendanceGroup(meeting.id)), findsNothing);
      expect(find.byKey(PendingApprovalsKeys.attendanceGroup(campaign.id)), findsOneWidget);
    });

    // REQ-035: the board approves only João's: 1 approved, 24 pending
    testWidgets('should approve only one attendance when tapping approve on it', (tester) async {
      final attendances = _attendancesWith(_meetingWithJoao());
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);
      expect(find.descendant(of: find.byKey(_approveJoao), matching: find.text(S.approve)), findsOneWidget);

      attendances.pendingAttendances = pendingAttendancesOf(meeting, 24);
      await tester.tap(find.byKey(_approveJoao));
      await pumpAmbient(tester);

      expect(attendances.approvedIds, [_joaoAttendanceId]);
      expect(attendances.approveAllCalls, 0);
      expect(attendances.pendingCalls, 2);
      expect(
        tester.widget<Text>(find.byKey(PendingApprovalsKeys.attendanceGroupTitle(meeting.id))).data,
        'Reunião de 5 de agosto (24)',
      );
      expect(find.byKey(PendingApprovalsKeys.attendance(_joaoAttendanceId)), findsNothing);
      expect(find.text('João Souza'), findsNothing);
    });

    // REQ-035: approved attendances count points, so the ranking is read again
    testWidgets('should invalidate the ranking after approving', (tester) async {
      const year = LionsYear(2026);
      var rankingReads = 0;
      final attendances = _attendancesWith(_meetingWithJoao());
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          membershipDecisionRepositoryProvider.overrideWithValue(FakeMembershipDecisionRepository()),
          attendanceApprovalRepositoryProvider.overrideWithValue(attendances),
          activityPollProvider.overrideWith((ref, _) async => null),
          pollResultProvider.overrideWith((ref, _) async => const PollResult(days: [], entries: [])),
          clubRankingProvider('club-a', year).overrideWith((ref) async {
            rankingReads++;
            return Ranking.from(year: year, scores: const [], status: YearStatus.open(year), hasActivity: true);
          }),
        ],
      );
      await pumpApp(tester, const PendingApprovalsPage(), size: _tallScreen, container: container);
      await pumpAmbient(tester);
      final subscription = container.listen(clubRankingProvider('club-a', year), (_, _) {});
      addTearDown(subscription.close);
      await pumpAmbient(tester);
      expect(rankingReads, 1);

      await tester.tap(find.byKey(_approveJoao));
      await pumpAmbient(tester);
      expect(rankingReads, 2);

      await tester.tap(find.byKey(_approveAllMeeting));
      await pumpAmbient(tester);
      expect(rankingReads, 3);
    });

    // REQ-035: the attendance was decided meanwhile: the board is told and the list is read again
    testWidgets('should show already decided and reload when the attendance was decided', (tester) async {
      final attendances = _attendancesWith(_meetingWithJoao())
        ..approveResult = const Result<AttendanceApprovalError?>.success(AttendanceApprovalError.notPending);
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);

      attendances.pendingAttendances = pendingAttendancesOf(meeting, 24);
      await tester.tap(find.byKey(_approveJoao));
      await pumpAmbient(tester);

      expect(find.text(S.attendanceAlreadyDecided), findsOneWidget);
      expect(S.attendanceAlreadyDecided, 'Esta presença já foi decidida. A lista foi atualizada.');
      expect(AttendanceApprovalError.notPending.label, S.attendanceAlreadyDecided);
      expect(attendances.pendingCalls, 2);
      expect(find.byKey(PendingApprovalsKeys.attendance(_joaoAttendanceId)), findsNothing);
    });

    // REQ-035: without connection nothing is approved and the list stays
    testWidgets('should show the failure message and keep the list when approving fails', (tester) async {
      final attendances = _attendancesWith(_meetingWithJoao())
        ..approveResult = const Result<AttendanceApprovalError?>.failure(NetworkFailure())
        ..approveAllResult = const Result<void>.failure(NetworkFailure());
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);

      for (final key in [_approveJoao, _approveAllMeeting]) {
        await tester.tap(find.byKey(key));
        await pumpAmbient(tester);

        expect(find.text(const NetworkFailure().message), findsOneWidget);
        expect(find.byKey(PendingApprovalsKeys.attendance(_joaoAttendanceId)), findsOneWidget);
        expect(_isEnabled(tester, _approveJoao), isTrue);
        expect(_isEnabled(tester, _approveAllMeeting), isTrue);

        // Lets the message leave before the next attempt.
        await tester.pump(const Duration(seconds: 10));
        await pumpAmbient(tester);
      }
      expect(attendances.approveCalls, 1);
      expect(attendances.approveAllCalls, 1);
    });

    testWidgets('should draw the check on the approve button before the item leaves', (tester) async {
      final attendances = _attendancesWith(_meetingWithJoao());
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);

      attendances.pendingAttendances = pendingAttendancesOf(meeting, 24);
      await _tapAndPump(tester, _approveJoao);

      expect(find.descendant(of: find.byKey(_approveJoao), matching: find.byType(SuccessCheck)), findsOneWidget);
      await pumpAmbient(tester);
      expect(find.byKey(_approveJoao), findsNothing);
    });

    testWidgets('should show no check when approving fails', (tester) async {
      final attendances = _attendancesWith(_meetingWithJoao())
        ..approveResult = const Result<AttendanceApprovalError?>.failure(NetworkFailure())
        ..approveAllResult = const Result<void>.failure(NetworkFailure());
      final repository = _repositoryWith([_carlos])..decisionResult = const Result.failure(NetworkFailure());
      await _pumpPage(tester, repository, attendances: attendances, size: _tallScreen);

      for (final key in [_approveJoao, _approveAllMeeting, PendingApprovalsKeys.approve('r1')]) {
        await _tapAndPump(tester, key);

        expect(find.byType(SuccessCheck), findsNothing, reason: '$key');
        await pumpAmbient(tester);
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('should call approve all once on double tap', (tester) async {
      final held = Completer<Result<void>>();
      final attendances = _attendancesWith(_meetingWithJoao())..approveAllHeld = held;
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);

      await _tapAndPump(tester, _approveAllMeeting);
      await _tapAndPump(tester, _approveAllMeeting);

      expect(attendances.approveAllCalls, 1);
      expect(
        find.descendant(of: find.byKey(_approveAllMeeting), matching: find.byType(CircularProgressIndicator)),
        findsOneWidget,
      );

      held.complete(const Result<void>.success(null));
      await pumpAmbient(tester);

      expect(attendances.approveAllCalls, 1);
    });

    testWidgets('should call approve once on double tap', (tester) async {
      final held = Completer<Result<AttendanceApprovalError?>>();
      final attendances = _attendancesWith(_meetingWithJoao())..approveHeld = held;
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);

      await _tapAndPump(tester, _approveJoao);
      await _tapAndPump(tester, _approveJoao);

      expect(attendances.approveCalls, 1);
      expect(
        find.descendant(of: find.byKey(_approveJoao), matching: find.byType(CircularProgressIndicator)),
        findsOneWidget,
      );

      held.complete(const Result<AttendanceApprovalError?>.success(null));
      await pumpAmbient(tester);

      expect(attendances.approveCalls, 1);
    });

    testWidgets('should disable every button while approving', (tester) async {
      final held = Completer<Result<AttendanceApprovalError?>>();
      final attendances = _attendancesWith([
        ..._meetingWithJoao(),
        ...pendingAttendancesOf(campaign, 1),
      ])..approveHeld = held;
      final repository = _repositoryWith([_carlos]);
      await _pumpPage(tester, repository, attendances: attendances, size: _tallScreen);

      await _tapAndPump(tester, _approveJoao);

      final others = [
        _approveJoao,
        _approveAllMeeting,
        PendingApprovalsKeys.approveAll(campaign.id),
        PendingApprovalsKeys.attendanceApprove('${meeting.id}-0'),
        PendingApprovalsKeys.approve('r1'),
        PendingApprovalsKeys.reject('r1'),
      ];
      for (final key in others) {
        expect(_isEnabled(tester, key), isFalse, reason: '$key');
        await _tapAndPump(tester, key);
      }
      expect(attendances.approveCalls, 1);
      expect(attendances.approveAllCalls, 0);
      expect(repository.approved, isEmpty);
      expect(repository.rejected, isEmpty);

      held.complete(const Result<AttendanceApprovalError?>.success(null));
      await _pumpFrames(tester);
      await pumpAmbient(tester);

      for (final key in others) {
        expect(_isEnabled(tester, key), isTrue, reason: '$key');
      }
    });

    testWidgets('should disable the attendance buttons while a membership request is decided', (tester) async {
      final held = Completer<Result<MembershipDecisionOutcome>>();
      final repository = _repositoryWith([_carlos])..held = held;
      final attendances = _attendancesWith(_meetingWithJoao());
      await _pumpPage(tester, repository, attendances: attendances, size: _tallScreen);

      await _tapAndPump(tester, PendingApprovalsKeys.approve('r1'));

      expect(_isEnabled(tester, _approveJoao), isFalse);
      expect(_isEnabled(tester, _approveAllMeeting), isFalse);

      held.complete(const Result.success(MembershipDecisionOutcome.decided));
      await pumpAmbient(tester);
    });

    testWidgets('should remove an approved attendance without animation when motion is reduced', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final attendances = _attendancesWith(_meetingWithJoao());
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);

      attendances.pendingAttendances = pendingAttendancesOf(meeting, 24);
      await tester.tap(find.byKey(_approveJoao));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(PendingApprovalsKeys.attendance(_joaoAttendanceId)), findsNothing);
      await pumpAmbient(tester);
    });

    // REQ-036: the board rejects João's attendance of 05/08, worth 10 points: 0 points for it, "recusada" for João
    testWidgets('should reject only one attendance when tapping reject on it', (tester) async {
      final attendances = _attendancesWith(_meetingWithJoao());
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);
      expect(find.descendant(of: find.byKey(_rejectJoao), matching: find.text(S.reject)), findsOneWidget);
      expect(S.reject, 'Recusar');

      attendances.pendingAttendances = pendingAttendancesOf(meeting, 24);
      await tester.tap(find.byKey(_rejectJoao));
      await pumpAmbient(tester);

      expect(attendances.rejectedIds, [_joaoAttendanceId]);
      expect(attendances.approveCalls, 0);
      expect(attendances.approveAllCalls, 0);
      expect(attendances.pendingCalls, 2);
      expect(
        tester.widget<Text>(find.byKey(PendingApprovalsKeys.attendanceGroupTitle(meeting.id))).data,
        'Reunião de 5 de agosto (24)',
      );
      expect(find.byKey(PendingApprovalsKeys.attendance(_joaoAttendanceId)), findsNothing);
      expect(find.text('João Souza'), findsNothing);
    });

    // REQ-036: rejecting the last pending attendance leaves nothing to approve
    // REQ-084: 1 pending attendance and 0 requests, the board rejects: 1 "Tudo em dia!"
    testWidgets('should show "Tudo em dia!" after rejecting the last attendance', (tester) async {
      final attendances = _attendancesWith([_meetingWithJoao().first]);
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances);

      attendances.pendingAttendances = [];
      await tester.tap(find.byKey(_rejectJoao));
      await pumpAmbient(tester);

      expect(attendances.rejectedIds, [_joaoAttendanceId]);
      expect(find.byKey(PendingApprovalsKeys.attendanceGroup(meeting.id)), findsNothing);
      expect(find.text(S.allCaughtUp), findsOneWidget);
      expect(find.text(S.noPendingApprovals), findsNothing);
    });

    // REQ-036: a decision reads the ranking again
    testWidgets('should invalidate the ranking after rejecting', (tester) async {
      const year = LionsYear(2026);
      var rankingReads = 0;
      final container = ProviderContainer(
        retry: (_, _) => null,
        overrides: [
          membershipDecisionRepositoryProvider.overrideWithValue(FakeMembershipDecisionRepository()),
          attendanceApprovalRepositoryProvider.overrideWithValue(_attendancesWith(_meetingWithJoao())),
          activityPollProvider.overrideWith((ref, _) async => null),
          pollResultProvider.overrideWith((ref, _) async => const PollResult(days: [], entries: [])),
          clubRankingProvider('club-a', year).overrideWith((ref) async {
            rankingReads++;
            return Ranking.from(year: year, scores: const [], status: YearStatus.open(year), hasActivity: true);
          }),
        ],
      );
      await pumpApp(tester, const PendingApprovalsPage(), size: _tallScreen, container: container);
      await pumpAmbient(tester);
      final subscription = container.listen(clubRankingProvider('club-a', year), (_, _) {});
      addTearDown(subscription.close);
      await pumpAmbient(tester);
      expect(rankingReads, 1);

      await tester.tap(find.byKey(_rejectJoao));
      await pumpAmbient(tester);

      expect(rankingReads, 2);
    });

    // REQ-036: the attendance was decided meanwhile: the board is told and the list is read again
    testWidgets('should show already decided and reload when rejecting a decided attendance', (tester) async {
      final attendances = _attendancesWith(_meetingWithJoao())
        ..rejectResult = const Result<AttendanceApprovalError?>.success(AttendanceApprovalError.notPending);
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);

      attendances.pendingAttendances = pendingAttendancesOf(meeting, 24);
      await tester.tap(find.byKey(_rejectJoao));
      await pumpAmbient(tester);

      expect(find.text(S.attendanceAlreadyDecided), findsOneWidget);
      expect(attendances.pendingCalls, 2);
      expect(find.byKey(PendingApprovalsKeys.attendance(_joaoAttendanceId)), findsNothing);
    });

    // REQ-036: without connection nothing is rejected and the list stays
    testWidgets('should show the failure message and keep the list when rejecting fails', (tester) async {
      final attendances = _attendancesWith(_meetingWithJoao())
        ..rejectResult = const Result<AttendanceApprovalError?>.failure(NetworkFailure());
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);

      await tester.tap(find.byKey(_rejectJoao));
      await pumpAmbient(tester);

      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(find.byKey(PendingApprovalsKeys.attendance(_joaoAttendanceId)), findsOneWidget);
      expect(attendances.rejectCalls, 1);
      expect(attendances.pendingCalls, 1);
      expect(_isEnabled(tester, _rejectJoao), isTrue);
      expect(_isEnabled(tester, _approveJoao), isTrue);
      expect(_isEnabled(tester, _approveAllMeeting), isTrue);
    });

    // REQ-036: a second tap while rejecting is ignored
    testWidgets('should call reject once on double tap', (tester) async {
      final held = Completer<Result<AttendanceApprovalError?>>();
      final attendances = _attendancesWith(_meetingWithJoao())..rejectHeld = held;
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);

      await _tapAndPump(tester, _rejectJoao);
      await _tapAndPump(tester, _rejectJoao);

      expect(attendances.rejectCalls, 1);
      expect(
        find.descendant(of: find.byKey(_rejectJoao), matching: find.byType(CircularProgressIndicator)),
        findsOneWidget,
      );

      held.complete(const Result<AttendanceApprovalError?>.success(null));
      await pumpAmbient(tester);

      expect(attendances.rejectCalls, 1);
    });

    // REQ-036: while one attendance is rejected no other decision starts
    testWidgets('should disable every button while rejecting', (tester) async {
      final held = Completer<Result<AttendanceApprovalError?>>();
      final attendances = _attendancesWith([
        ..._meetingWithJoao(),
        ...pendingAttendancesOf(campaign, 1),
      ])..rejectHeld = held;
      final repository = _repositoryWith([_carlos]);
      await _pumpPage(tester, repository, attendances: attendances, size: _tallScreen);

      await _tapAndPump(tester, _rejectJoao);

      expect(
        find.descendant(of: find.byKey(_rejectJoao), matching: find.byType(CircularProgressIndicator)),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final others = [
        _rejectJoao,
        _approveJoao,
        _approveAllMeeting,
        PendingApprovalsKeys.approveAll(campaign.id),
        PendingApprovalsKeys.attendanceApprove('${meeting.id}-0'),
        PendingApprovalsKeys.attendanceReject('${meeting.id}-0'),
        PendingApprovalsKeys.approve('r1'),
        PendingApprovalsKeys.reject('r1'),
      ];
      for (final key in others) {
        expect(_isEnabled(tester, key), isFalse, reason: '$key');
        await _tapAndPump(tester, key);
      }
      expect(attendances.rejectCalls, 1);
      expect(attendances.approveCalls, 0);
      expect(attendances.approveAllCalls, 0);
      expect(repository.approved, isEmpty);
      expect(repository.rejected, isEmpty);

      held.complete(const Result<AttendanceApprovalError?>.success(null));
      await _pumpFrames(tester);
      await pumpAmbient(tester);

      for (final key in others) {
        expect(_isEnabled(tester, key), isTrue, reason: '$key');
      }
    });

    // REQ-036: while an attendance is approved no rejection starts
    testWidgets('should disable the reject buttons while approving', (tester) async {
      final held = Completer<Result<AttendanceApprovalError?>>();
      final attendances = _attendancesWith(_meetingWithJoao())..approveHeld = held;
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);

      await _tapAndPump(tester, _approveJoao);

      for (final key in [_rejectJoao, PendingApprovalsKeys.attendanceReject('${meeting.id}-0')]) {
        expect(_isEnabled(tester, key), isFalse, reason: '$key');
        await _tapAndPump(tester, key);
      }
      expect(attendances.rejectCalls, 0);

      held.complete(const Result<AttendanceApprovalError?>.success(null));
      await _pumpFrames(tester);
      await pumpAmbient(tester);

      expect(_isEnabled(tester, _rejectJoao), isTrue);
    });

    // REQ-036: with reduced motion the rejected attendance leaves at once
    testWidgets('should remove a rejected attendance without animation when motion is reduced', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
        disableAnimations: true,
      );
      addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
      final attendances = _attendancesWith(_meetingWithJoao());
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);

      attendances.pendingAttendances = pendingAttendancesOf(meeting, 24);
      await tester.tap(find.byKey(_rejectJoao));
      await tester.pump();
      await tester.pump();

      expect(find.byKey(PendingApprovalsKeys.attendance(_joaoAttendanceId)), findsNothing);
      await pumpAmbient(tester);
    });

    // REQ-054: meeting of 08/12 with 5 pending, 30 pending in total, and the board cancels it: 0 of 08/12, 25 pending
    testWidgets('should drop the group of a canceled activity on reload', (tester) async {
      final date = DateTime(2026, 8, 12);
      final open = activityOn('act-1208', 'Reunião de 12 de agosto', date);
      final canceled = activityOn(open.id, open.name, date, canceledAt: DateTime(2026, 8, 13));
      final attendances = _attendancesWith([...pendingAttendancesOf(open, 5), ...pendingAttendancesOf(meeting, 25)]);
      await _pumpPage(tester, FakeMembershipDecisionRepository(), attendances: attendances, size: _tallScreen);

      expect(find.text(S.pendingAttendanceGroup('Reunião de 12 de agosto', 5)), findsOneWidget);

      attendances.pendingAttendances = [...pendingAttendancesOf(canceled, 5), ...pendingAttendancesOf(meeting, 25)];
      ProviderScope.containerOf(tester.element(find.byType(PendingApprovalsPage))).invalidate(pendingApprovalsProvider);
      await pumpAmbient(tester);

      expect(find.byKey(PendingApprovalsKeys.attendanceGroup('act-1208')), findsNothing);
      expect(find.text(S.pendingAttendanceGroup('Reunião de 12 de agosto', 5)), findsNothing);
      expect(find.text(S.pendingAttendanceGroup('Reunião de 5 de agosto', 25)), findsOneWidget);
      for (final item in pendingAttendancesOf(canceled, 5)) {
        expect(find.byKey(PendingApprovalsKeys.attendance(item.attendance.id)), findsNothing);
      }
      _expectAttendancesInGroup(meeting, 25);
    });
  });
}
