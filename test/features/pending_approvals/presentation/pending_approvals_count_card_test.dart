import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/pages/pending_approvals_page.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/widgets/pending_approvals_count_card.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance;

import '../../../helpers/attendance_approval_fakes.dart';
import '../../../helpers/membership_decision_fakes.dart';
import '../../../helpers/pending_attendance_fixtures.dart';
import '../../../helpers/pump_app.dart';

final _twoRequests = [
  requestCreatedAt('r1', DateTime(2026, 12, 3, 20)),
  requestCreatedAt('r2', DateTime(2026, 12, 3, 21)),
];

FakeAttendanceApprovalRepository _attendances(int count) =>
    FakeAttendanceApprovalRepository()..pendingAttendances = pendingAttendancesOf(meeting, count);

FakeMembershipDecisionRepository _requests(List<MembershipRequest> requests) =>
    FakeMembershipDecisionRepository()..pendingResult = Result.success(requests);

ProviderContainer _container(FakeAttendanceApprovalRepository attendances, FakeMembershipDecisionRepository requests) =>
    ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        attendanceApprovalRepositoryProvider.overrideWithValue(attendances),
        membershipDecisionRepositoryProvider.overrideWithValue(requests),
      ],
    );

Future<void> _pumpCard(
  WidgetTester tester,
  FakeAttendanceApprovalRepository attendances,
  FakeMembershipDecisionRepository requests, {
  bool settle = true,
}) async {
  await pumpAppWithRouter(
    tester,
    const Scaffold(body: Column(children: [PendingApprovalsCountCard()])),
    container: _container(attendances, requests),
    destinations: const [Routes.pendingApprovals],
  );
  if (settle) await tester.pumpAndSettle();
}

final _card = find.byKey(PendingApprovalsKeys.countCard);

void _expectCardText(String text) {
  expect(_card, findsOneWidget);
  expect(find.descendant(of: _card, matching: find.text(text)), findsOneWidget);
}

void _expectNothing() {
  expect(_card, findsNothing);
  expect(find.byType(Text), findsNothing);
}

void main() {
  group('PendingApprovalsCountCard', () {
    // REQ-038: 25 pending attendances and 2 membership requests: "25 presenças e 2 cadastros para aprovar"
    testWidgets('should show 25 attendances and 2 requests when both are pending', (tester) async {
      await _pumpCard(tester, _attendances(25), _requests(_twoRequests));

      _expectCardText('25 presenças e 2 cadastros para aprovar');
    });

    // REQ-038: 5 pending attendances and 0 requests: "5 presenças para aprovar"
    testWidgets('should show only attendances when there are no requests', (tester) async {
      await _pumpCard(tester, _attendances(5), _requests(const []));

      _expectCardText('5 presenças para aprovar');
    });

    // REQ-038: 0 pending attendances and 2 requests: "2 cadastros para aprovar"
    testWidgets('should show only requests when there are no attendances', (tester) async {
      await _pumpCard(tester, _attendances(0), _requests(_twoRequests));

      _expectCardText('2 cadastros para aprovar');
    });

    // REQ-038: 1 pending attendance and 1 request: "1 presença e 1 cadastro para aprovar"
    testWidgets('should use singular when there is one of each', (tester) async {
      await _pumpCard(tester, _attendances(1), _requests([_twoRequests.first]));

      _expectCardText('1 presença e 1 cadastro para aprovar');
    });

    // REQ-038: nothing pending: no card
    testWidgets('should show nothing when nothing is pending', (tester) async {
      await _pumpCard(tester, _attendances(0), _requests(const []));

      _expectNothing();
    });

    // REQ-038: pending approvals still loading: no card
    testWidgets('should show nothing while loading', (tester) async {
      final attendances = _attendances(25)..pendingHeld = Completer<Result<List<PendingAttendance>>>();

      await _pumpCard(tester, attendances, _requests(_twoRequests), settle: false);
      await tester.pump();

      _expectNothing();
    });

    // REQ-038: loading the pending approvals fails: no card and no error on the home screen
    testWidgets('should show nothing when loading fails', (tester) async {
      final attendances = _attendances(25)
        ..pendingResult = const Result<List<PendingAttendance>>.failure(NetworkFailure());

      await _pumpCard(tester, attendances, _requests(_twoRequests));

      _expectNothing();
      expect(tester.takeException(), isNull);
    });

    // REQ-038: the board taps the number: pending approvals opens with 27 items
    testWidgets('should open pending approvals with 27 items when the board taps the number', (tester) async {
      final attendances = _attendances(25);
      final requests = _requests(_twoRequests);
      await _pumpCard(tester, attendances, requests);

      await tester.tap(_card);
      await tester.pumpAndSettle();

      expect(find.text('destino: ${Routes.pendingApprovals}'), findsOneWidget);

      // Unmounts the first app so that the page gets its own provider scope.
      await tester.pumpWidget(const SizedBox.shrink());
      await pumpApp(
        tester,
        const PendingApprovalsPage(),
        container: _container(attendances, requests),
        size: const Size(360, 4000),
      );
      await tester.pumpAndSettle();

      final attendanceItems = [
        for (final item in pendingAttendancesOf(meeting, 25))
          ...find.byKey(PendingApprovalsKeys.attendance(item.attendance.id)).evaluate(),
      ];
      final requestItems = [
        for (final request in _twoRequests) ...find.byKey(PendingApprovalsKeys.request(request.id)).evaluate(),
      ];
      expect(attendanceItems, hasLength(25));
      expect(requestItems, hasLength(2));
      expect(attendanceItems.length + requestItems.length, 27);
    });

    // REQ-038: the number of pending approvals enters and changes with an effect
    testWidgets('should animate the card entrance and number change', (tester) async {
      await _pumpCard(tester, _attendances(25), _requests(_twoRequests));

      expect(find.ancestor(of: _card, matching: find.byType(StaggeredEntrance)), findsOneWidget);
      expect(find.descendant(of: _card, matching: find.byType(AnimatedSwitcher)), findsOneWidget);
    });
  });
}
