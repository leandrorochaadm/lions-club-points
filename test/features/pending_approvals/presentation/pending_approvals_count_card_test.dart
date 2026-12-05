import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/attendance/domain/entities/pending_attendance.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/attendance_approval_providers.dart';
import 'package:lions_club_points/features/club/domain/entities/club.dart';
import 'package:lions_club_points/features/club/domain/entities/club_time_zone.dart';
import 'package:lions_club_points/features/club/presentation/providers/club_providers.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/presentation/providers/membership_decision_providers.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/pages/pending_approvals_page.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/providers/pending_approvals_providers.dart';
import 'package:lions_club_points/features/pending_approvals/presentation/widgets/pending_approvals_count_card.dart';
import 'package:tekton_core/tekton_core.dart' show AnimatedCount, ExpandReveal, StaggeredEntrance;
import 'package:lions_club_points/features/activity_poll/domain/entities/poll_result.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/activity_poll_providers.dart';
import 'package:lions_club_points/features/activity_poll/presentation/providers/poll_result_providers.dart';

import '../../../helpers/attendance_approval_fakes.dart';
import '../../../helpers/membership_decision_fakes.dart';
import '../../../helpers/pending_attendance_fixtures.dart';
import '../../../helpers/pump_app.dart';

final _twoRequests = [
  requestCreatedAt('r1', DateTime(2026, 12, 3, 20)),
  requestCreatedAt('r2', DateTime(2026, 12, 3, 21)),
];

/// "Today" of the tests: 11/08, noon on the São Paulo clock.
final _now = DateTime.utc(2026, 8, 11, 15);

/// Instant the attendances of the REQ-038 tests were marked: 08/08.
final _markedAt = DateTime.utc(2026, 8, 8, 15);

Club _club({ClubTimeZone timeZone = ClubTimeZone.saoPaulo}) => Club(
  id: 'club-a',
  name: 'Lions Clube de Ji-Paraná',
  city: 'Ji-Paraná',
  state: 'RO',
  division: 'A',
  district: 'LD-4',
  cnpj: '12345678000195',
  address: 'Rua X',
  presidentName: 'Maria Silva',
  presidentWhatsApp: '69999990001',
  secretaryName: 'Carlos Souza',
  secretaryWhatsApp: '69999990002',
  slug: 'modelo-7k2m',
  timeZone: timeZone,
);

FakeAttendanceApprovalRepository _attendances(int count) =>
    FakeAttendanceApprovalRepository()..pendingAttendances = pendingAttendancesOf(meeting, count, createdAt: _markedAt);

FakeAttendanceApprovalRepository _attendancesOf(List<PendingAttendance> attendances) =>
    FakeAttendanceApprovalRepository()..pendingAttendances = attendances;

FakeMembershipDecisionRepository _requests(List<MembershipRequest> requests) =>
    FakeMembershipDecisionRepository()..pendingResult = Result.success(requests);

ProviderContainer _container(
  FakeAttendanceApprovalRepository attendances,
  FakeMembershipDecisionRepository requests, {
  ClubTimeZone timeZone = ClubTimeZone.saoPaulo,
}) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    attendanceApprovalRepositoryProvider.overrideWithValue(attendances),
    activityPollProvider.overrideWith((ref, _) async => null),
    pollResultProvider.overrideWith((ref, _) async => const PollResult(days: [], entries: [])),
    membershipDecisionRepositoryProvider.overrideWithValue(requests),
    currentClubProvider.overrideWith((ref) async => _club(timeZone: timeZone)),
    nowProvider.overrideWithValue(_now),
  ],
);

Future<ProviderContainer> _pumpCard(
  WidgetTester tester,
  FakeAttendanceApprovalRepository attendances,
  FakeMembershipDecisionRepository requests, {
  bool settle = true,
  ClubTimeZone timeZone = ClubTimeZone.saoPaulo,
  bool reduceMotion = false,
}) async {
  final container = _container(attendances, requests, timeZone: timeZone);
  await pumpAppWithRouter(
    tester,
    Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: const Scaffold(body: Column(children: [PendingApprovalsCountCard()])),
      ),
    ),
    container: container,
    destinations: const [Routes.pendingApprovals],
  );
  if (settle) await tester.pumpAndSettle();
  return container;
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

final _waitingMembers = find.byKey(PendingApprovalsKeys.waitingMembers);
final _oldestWait = find.byKey(PendingApprovalsKeys.oldestWait);

/// A phrase as the board reads it, however the card splits it in texts; empty when it is not on screen.
String _phrase(WidgetTester tester, Finder phrase) => tester
    .widgetList<Text>(find.descendant(of: phrase, matching: find.byType(Text), matchRoot: true))
    .map((text) => text.data ?? text.textSpan?.toPlainText() ?? '')
    .join();

/// The number of waiting members inside its phrase.
int _waitingNumber(WidgetTester tester) =>
    int.parse(RegExp(r'\d+').firstMatch(_phrase(tester, _waitingMembers))!.group(0)!);

/// [count] members, each with one pending attendance of the meeting marked on 08/08.
List<PendingAttendance> _oneEach(int count) => [
  for (var i = 0; i < count; i++)
    pendingAttendanceOf(
      'att-$i',
      activity: meeting,
      member: memberNamed('mem-$i', 'Associado $i'),
      createdAt: _markedAt,
    ),
];

void _expectNoWaitingPhrases() {
  expect(_waitingMembers, findsNothing);
  expect(_oldestWait, findsNothing);
  expect(find.textContaining('para ver os pontos'), findsNothing);
  expect(find.textContaining('A mais antiga'), findsNothing);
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

  group('PendingApprovalsCountCard waiting members', () {
    // REQ-083: 25 pending attendances of 8 members, the oldest marked on 08/05, today 08/11:
    // "8 associados esperam para ver os pontos" and "A mais antiga espera há 6 dias"
    testWidgets('should show 8 waiting members and 6 days of wait', (tester) async {
      final members = [for (var i = 1; i <= 8; i++) memberNamed('mem-$i', 'Associado $i')];
      final attendances = [
        for (var i = 0; i < 20; i++)
          pendingAttendanceOf(
            'meeting-$i',
            activity: meeting,
            member: members[i % 8],
            createdAt: i == 0 ? DateTime.utc(2026, 8, 5, 15) : DateTime.utc(2026, 8, 6 + i % 5, 15),
          ),
        for (var i = 0; i < 5; i++)
          pendingAttendanceOf(
            'campaign-$i',
            activity: campaign,
            member: members[i],
            createdAt: DateTime.utc(2026, 8, 9, 20),
          ),
      ];

      await _pumpCard(tester, _attendancesOf(attendances), _requests(const []));

      _expectCardText('25 presenças para aprovar');
      expect(_phrase(tester, _waitingMembers), '8 associados esperam para ver os pontos');
      expect(_phrase(tester, _oldestWait), 'A mais antiga espera há 6 dias');
    });

    // REQ-083: João with 2 pending attendances and nobody else, the oldest from yesterday:
    // "1 associado espera para ver os pontos" and "A mais antiga espera há 1 dia"
    testWidgets('should show the singular for 1 member waiting since yesterday', (tester) async {
      final joao = memberNamed('mem-joao', 'João');
      final attendances = [
        pendingAttendanceOf('att-1', activity: meeting, member: joao, createdAt: DateTime.utc(2026, 8, 10, 22)),
        pendingAttendanceOf('att-2', activity: campaign, member: joao, createdAt: DateTime.utc(2026, 8, 11, 12)),
      ];

      await _pumpCard(tester, _attendancesOf(attendances), _requests(const []));

      expect(_phrase(tester, _waitingMembers), '1 associado espera para ver os pontos');
      expect(_phrase(tester, _oldestWait), 'A mais antiga espera há 1 dia');
    });

    // REQ-083: 3 pending attendances marked today: 0 days, "A mais antiga é de hoje"
    testWidgets('should show "A mais antiga é de hoje" when every attendance is from today', (tester) async {
      final attendances = [
        for (var i = 0; i < 3; i++)
          pendingAttendanceOf('att-$i', activity: meeting, createdAt: DateTime.utc(2026, 8, 11, 4 + i)),
      ];

      await _pumpCard(tester, _attendancesOf(attendances), _requests(const []));

      expect(_phrase(tester, _waitingMembers), '3 associados esperam para ver os pontos');
      expect(_phrase(tester, _oldestWait), 'A mais antiga é de hoje');
    });

    // REQ-083: 0 pending attendances and 2 membership requests: 0 phrases
    testWidgets('should show no waiting phrase when only membership requests are pending', (tester) async {
      await _pumpCard(tester, _attendances(0), _requests(_twoRequests));

      _expectCardText('2 cadastros para aprovar');
      _expectNoWaitingPhrases();
    });

    // REQ-083: attendance marked at 23h30 of 08/05 in Ji-Paraná (00h30 of 08/06 in Brasília), today 08/11:
    // "A mais antiga espera há 6 dias"
    testWidgets('should count the days on the Ji-Paraná clock', (tester) async {
      final attendances = [
        pendingAttendanceOf('att-1', activity: meeting, createdAt: DateTime.utc(2026, 8, 6, 3, 30)),
      ];

      await _pumpCard(tester, _attendancesOf(attendances), _requests(const []), timeZone: ClubTimeZone.portoVelho);

      expect(_phrase(tester, _oldestWait), 'A mais antiga espera há 6 dias');
    });

    // REQ-083: 8 members waiting, the board approves the attendances of 1 of them: 1 count from 8 to 7
    testWidgets('should count from 8 down to 7 when the attendances of 1 member are approved', (tester) async {
      final attendances = _attendancesOf(_oneEach(8));
      final container = await _pumpCard(tester, attendances, _requests(const []));
      expect(_phrase(tester, _waitingMembers), '8 associados esperam para ver os pontos');

      attendances.pendingAttendances = _oneEach(7);
      container.invalidate(pendingApprovalsProvider);
      await tester.pump();
      await tester.pump();

      final seen = <int>[_waitingNumber(tester)];
      expect(tester.hasRunningAnimations, isTrue);
      while (tester.hasRunningAnimations) {
        await tester.pump(const Duration(milliseconds: 16));
        seen.add(_waitingNumber(tester));
      }

      expect(
        tester.widget<AnimatedCount>(find.descendant(of: _waitingMembers, matching: find.byType(AnimatedCount))).value,
        7,
      );
      expect(seen.first, 8);
      expect(seen.last, 7);
      for (var i = 1; i < seen.length; i++) {
        expect(seen[i], lessThanOrEqualTo(seen[i - 1]));
      }
      expect(_phrase(tester, _waitingMembers), '7 associados esperam para ver os pontos');
    });

    // REQ-083: "reduce motion" on, 8 members waiting and the attendances of 1 are approved: 7 at once, 0 counts
    testWidgets('should show 7 at once with reduce motion on', (tester) async {
      final attendances = _attendancesOf(_oneEach(8));
      final container = await _pumpCard(tester, attendances, _requests(const []), reduceMotion: true);

      attendances.pendingAttendances = _oneEach(7);
      container.invalidate(pendingApprovalsProvider);
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(_phrase(tester, _waitingMembers), '7 associados esperam para ver os pontos');
      expect(tester.hasRunningAnimations, isFalse);
    });

    // REQ-083: 1 member waiting, the board approves the last attendance: 0 phrases, 1 exit shrinking
    testWidgets('should shrink the phrases away when the last attendance is approved', (tester) async {
      final attendances = _attendancesOf(_oneEach(1));
      // The membership requests keep the card on screen, so only the phrases leave.
      final container = await _pumpCard(tester, attendances, _requests(_twoRequests));
      expect(_phrase(tester, _waitingMembers), '1 associado espera para ver os pontos');
      expect(find.ancestor(of: _waitingMembers, matching: find.byType(ExpandReveal)), findsOneWidget);

      attendances.pendingAttendances = [];
      container.invalidate(pendingApprovalsProvider);
      await tester.pump();
      await tester.pump();

      // One exit: the reveal that holds both phrases closes, shrinking.
      final reveals = tester.widgetList<ExpandReveal>(find.descendant(of: _card, matching: find.byType(ExpandReveal)));
      expect(reveals, hasLength(1));
      expect(reveals.single.expanded, isFalse);
      expect(tester.hasRunningAnimations, isTrue);

      await tester.pumpAndSettle();

      _expectCardText('2 cadastros para aprovar');
      _expectNoWaitingPhrases();
    });

    // REQ-083: "reduce motion" on, the last attendance approved: 0 phrases, 0 movements
    testWidgets('should take the phrases away at once with reduce motion on', (tester) async {
      final attendances = _attendancesOf(_oneEach(1));
      final container = await _pumpCard(tester, attendances, _requests(_twoRequests), reduceMotion: true);
      expect(_phrase(tester, _waitingMembers), '1 associado espera para ver os pontos');

      attendances.pendingAttendances = [];
      container.invalidate(pendingApprovalsProvider);
      await tester.pump();
      await tester.pump();
      await tester.pump();

      expect(tester.hasRunningAnimations, isFalse);
      _expectNoWaitingPhrases();
      _expectCardText('2 cadastros para aprovar');
    });

    // REQ-083: the phrases appear with a growing reveal and the number of members is a count
    testWidgets('should hold the phrases in a reveal with the number in a count', (tester) async {
      await _pumpCard(tester, _attendancesOf(_oneEach(8)), _requests(const []));

      expect(find.ancestor(of: _waitingMembers, matching: find.byType(ExpandReveal)), findsOneWidget);
      expect(find.ancestor(of: _oldestWait, matching: find.byType(ExpandReveal)), findsOneWidget);
      expect(find.descendant(of: _waitingMembers, matching: find.byType(AnimatedCount)), findsOneWidget);
      expect(find.descendant(of: _card, matching: _waitingMembers), findsOneWidget);
    });
  });
}
