import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/core/utils/formatters.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/pages/pending_approvals_page.dart';

import '../../../helpers/membership_decision_fakes.dart';
import '../../../helpers/pump_app.dart';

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

Future<void> _pumpPage(WidgetTester tester, FakeMembershipDecisionRepository repository, {bool settle = true}) async {
  await pumpApp(
    tester,
    const PendingApprovalsPage(),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [membershipDecisionRepositoryProvider.overrideWithValue(repository)],
    ),
  );
  if (settle) await tester.pumpAndSettle();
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
      await tester.pumpAndSettle();

      expect(repository.rejected, ['r1']);
      expect(repository.approved, isEmpty);
      expect(find.byKey(PendingApprovalsKeys.request('r1')), findsNothing);
      expect(find.text(S.noPendingApprovals), findsOneWidget);
    });

    // REQ-037: the board approves the request from "João Silva": 1 Member created
    testWidgets('should approve and remove the item when Aprovar is tapped', (tester) async {
      final repository = _repositoryWith([_joao]);
      await _pumpPage(tester, repository);

      repository.pendingResult = const Result.success(<MembershipRequest>[]);
      await tester.tap(find.byKey(PendingApprovalsKeys.approve('r2')));
      await tester.pumpAndSettle();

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

      await tester.pumpAndSettle();
    });

    testWidgets('should show error with retry when loading fails', (tester) async {
      final repository = FakeMembershipDecisionRepository()..pendingResult = const Result.failure(NetworkFailure());
      await _pumpPage(tester, repository);

      expect(find.byKey(StateViewsKeys.errorView), findsOneWidget);
      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(find.text(S.tryAgain), findsOneWidget);

      repository.pendingResult = Result.success([_carlos]);
      await tester.tap(find.byKey(StateViewsKeys.retry));
      await tester.pumpAndSettle();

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
      await tester.pumpAndSettle();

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
      await tester.pumpAndSettle();
    });

    testWidgets('should show already decided message and reload when decision was already made', (tester) async {
      final repository = _repositoryWith([_carlos])
        ..decisionResult = const Result.success(MembershipDecisionOutcome.alreadyDecided);
      await _pumpPage(tester, repository);

      repository.pendingResult = const Result.success(<MembershipRequest>[]);
      await tester.tap(find.byKey(PendingApprovalsKeys.approve('r1')));
      await tester.pumpAndSettle();

      expect(find.text(S.membershipRequestAlreadyDecided), findsOneWidget);
      expect(find.byKey(PendingApprovalsKeys.request('r1')), findsNothing);
      expect(find.text(S.noPendingApprovals), findsOneWidget);
    });

    testWidgets('should show failure message and keep the item when decision fails', (tester) async {
      final repository = _repositoryWith([_carlos])..decisionResult = const Result.failure(NetworkFailure());
      await _pumpPage(tester, repository);

      await tester.tap(find.byKey(PendingApprovalsKeys.approve('r1')));
      await tester.pumpAndSettle();

      expect(find.text(const NetworkFailure().message), findsOneWidget);
      expect(find.byKey(PendingApprovalsKeys.request('r1')), findsOneWidget);
      expect(_isEnabled(tester, PendingApprovalsKeys.approve('r1')), isTrue);
      expect(_isEnabled(tester, PendingApprovalsKeys.reject('r1')), isTrue);
    });

    testWidgets('should show permission message when decision is denied', (tester) async {
      final repository = _repositoryWith([_carlos])..decisionResult = const Result.failure(PermissionDenied());
      await _pumpPage(tester, repository);

      await tester.tap(find.byKey(PendingApprovalsKeys.reject('r1')));
      await tester.pumpAndSettle();

      expect(find.text('Você não tem permissão para fazer isso.'), findsOneWidget);
      expect(find.byKey(PendingApprovalsKeys.request('r1')), findsOneWidget);
    });

    testWidgets('should show blocked message when club is blocked', (tester) async {
      final repository = _repositoryWith([_carlos])..decisionResult = const Result.failure(ClubBlocked());
      await _pumpPage(tester, repository);

      await tester.tap(find.byKey(PendingApprovalsKeys.approve('r1')));
      await tester.pumpAndSettle();

      expect(find.text('Este clube está bloqueado. Fale com o administrador da plataforma.'), findsOneWidget);
      expect(find.byKey(PendingApprovalsKeys.request('r1')), findsOneWidget);
    });
  });
}
