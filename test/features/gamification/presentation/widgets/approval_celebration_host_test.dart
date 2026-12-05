import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/observability/telemetry_providers.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_router.dart';
import 'package:lions_club_points/features/attendance/domain/entities/attendance.dart';
import 'package:lions_club_points/features/attendance/presentation/providers/member_attendance_providers.dart';
import 'package:lions_club_points/features/gamification/presentation/providers/approval_celebration_providers.dart';
import 'package:lions_club_points/features/gamification/presentation/widgets/approval_celebration.dart';
import 'package:lions_club_points/features/gamification/presentation/widgets/approval_celebration_host.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/presentation/providers/member_access_providers.dart';
import 'package:lions_club_points/main.dart';

import '../../../../helpers/approval_celebration_helpers.dart';
import '../../../../helpers/member_attendance_fakes.dart';
import '../../../../helpers/pump_app.dart';
import '../../../../helpers/seen_approval_fakes.dart';

final _joao = MemberAccess(
  id: 'access-joao',
  clubId: 'club-1',
  memberId: 'joao',
  whatsApp: '11999990000',
  createdAt: DateTime(2026, 7, 1),
  clubSlug: 'lions-centro',
  memberName: 'João Silva',
);

/// Container of a session: signed in or not, the member access (null for the board) and the attendances.
ProviderContainer _session({
  required FakeMemberAttendanceRepository attendances,
  required FakeSeenApprovalRepository seen,
  bool signedIn = true,
  MemberAccess? access,
}) => ProviderContainer(
  retry: (_, _) => null,
  overrides: [
    isSignedInProvider.overrideWithValue(signedIn),
    myMemberAccessProvider.overrideWith((ref) async => access),
    memberAttendanceRepositoryProvider.overrideWithValue(attendances),
    seenApprovalRepositoryProvider.overrideWithValue(seen),
  ],
);

/// Opens the app: the host around a screen, as the `builder` of the app places it.
Future<void> _openApp(WidgetTester tester, ProviderContainer container, {bool reduceMotion = false}) async {
  await pumpApp(
    tester,
    Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: const ApprovalCelebrationHost(
          child: Scaffold(body: Center(child: Text('tela'))),
        ),
      ),
    ),
    container: container,
  );
  await _letTheCheckRun(tester);
}

/// Lets the access, the attendances and the seen ones be read.
Future<void> _letTheCheckRun(WidgetTester tester) async {
  for (var i = 0; i < 4; i++) {
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 16));
}

/// Sends the app to the background and brings it back, running [whileAway] in between.
Future<void> _leaveAndComeBack(WidgetTester tester, {FutureOr<void> Function()? whileAway}) async {
  for (final state in [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]) {
    tester.binding.handleAppLifecycleStateChanged(state);
    await tester.pump();
  }
  await whileAway?.call();
  for (final state in [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]) {
    tester.binding.handleAppLifecycleStateChanged(state);
    await tester.pump();
  }
  await _letTheCheckRun(tester);
}

/// Lets any celebration on the screen leave on its own, so no timer is left behind.
Future<void> _finish(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 3));
  await tester.pump(ApprovalCelebration.visibleFor);
  await tester.pumpAndSettle();
}

Attendance _approved(String id, int points) => celebrationAttendance(id, points: points);

void main() {
  group('ApprovalCelebrationHost', () {
    // REQ-080: attendance of 10 points approved, João opens the app: 1 celebration with "+10 pontos" and confetti
    testWidgets('should celebrate once when João opens the app', (tester) async {
      final attendances = FakeMemberAttendanceRepository()..attendances = [_approved('a1', 10)];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      await _openApp(tester, _session(attendances: attendances, seen: seen, access: _joao));

      expect(celebrationBand, findsOneWidget);
      expect(celebrationParticles, findsOneWidget);
      await countUntil(tester, 10);
      expect(celebrationPhrase(tester), '+10 pontos');
      expect(seen.seenOf('joao'), {'a1'});

      await _finish(tester);
      expect(celebrationBand, findsNothing);
    });

    // REQ-080: two attendances approved, of 10 and 5 points, João opens the app: 1 celebration with "+15 pontos"
    testWidgets('should celebrate the sum once for several approvals', (tester) async {
      final attendances = FakeMemberAttendanceRepository()..attendances = [_approved('a1', 10), _approved('a2', 5)];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      await _openApp(tester, _session(attendances: attendances, seen: seen, access: _joao));

      expect(celebrationBand, findsOneWidget);
      await countUntil(tester, 15);
      expect(celebrationPhrase(tester), '+15 pontos');

      await _finish(tester);
    });

    // REQ-080: João closes and opens the app again on the same device: 0 celebrations
    testWidgets('should not celebrate again when João opens the app a second time', (tester) async {
      final attendances = FakeMemberAttendanceRepository()..attendances = [_approved('a1', 10)];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      await _openApp(tester, _session(attendances: attendances, seen: seen, access: _joao));
      expect(celebrationBand, findsOneWidget);
      await _finish(tester);

      await tester.pumpWidget(const SizedBox.shrink());
      await _openApp(tester, _session(attendances: attendances, seen: seen, access: _joao));

      expect(celebrationBand, findsNothing);
      expect(celebrationParticles, findsNothing);
      await _finish(tester);
      expect(celebrationBand, findsNothing);
    });

    // REQ-080: app open in the background, the board approves an attendance of 10 points, João comes back to the app:
    // 1 celebration with "+10 pontos"
    testWidgets('should celebrate when João comes back to the app after an approval', (tester) async {
      final attendances = FakeMemberAttendanceRepository();
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      await _openApp(tester, _session(attendances: attendances, seen: seen, access: _joao));
      expect(celebrationBand, findsNothing);

      await _leaveAndComeBack(tester, whileAway: () => attendances.attendances = [_approved('a1', 10)]);

      expect(celebrationBand, findsOneWidget);
      await countUntil(tester, 10);
      expect(celebrationPhrase(tester), '+10 pontos');

      await _finish(tester);
    });

    // REQ-080: João comes back to the app with nothing new approved: 0 celebrations
    testWidgets('should not celebrate when João comes back with nothing new', (tester) async {
      final attendances = FakeMemberAttendanceRepository()..attendances = [_approved('a1', 10)];
      final seen = FakeSeenApprovalRepository(
        seen: {
          'joao': {'a1'},
        },
      );

      await _openApp(tester, _session(attendances: attendances, seen: seen, access: _joao));
      await _leaveAndComeBack(tester);

      expect(attendances.listCalls, 2);
      expect(celebrationBand, findsNothing);
      await _finish(tester);
    });

    // REQ-080: one check at a time: coming back while the check of the opening still runs does not start another
    testWidgets('should run one check at a time', (tester) async {
      final attendances = FakeMemberAttendanceRepository()..listHeld = Completer<Result<List<Attendance>>>();
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      await _openApp(tester, _session(attendances: attendances, seen: seen, access: _joao));
      expect(attendances.listCalls, 1);

      await _leaveAndComeBack(tester);
      expect(attendances.listCalls, 1);

      attendances.listHeld!.complete(Result.success([_approved('a1', 10)]));
      await _letTheCheckRun(tester);

      expect(celebrationBand, findsOneWidget);
      await _finish(tester);
    });

    // REQ-080: "reduce motion" on, attendance of 10 points approved: "+10 pontos" with short count, 0 confetti,
    // 1 vibration
    testWidgets('should celebrate without confetti and vibrate once with reduce motion on', (tester) async {
      final vibrations = recordVibrations(tester);
      final attendances = FakeMemberAttendanceRepository()..attendances = [_approved('a1', 10)];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      await _openApp(tester, _session(attendances: attendances, seen: seen, access: _joao), reduceMotion: true);

      expect(celebrationBand, findsOneWidget);
      final count = await countUntil(tester, 10);
      expect(count.elapsed, lessThanOrEqualTo(const Duration(milliseconds: 180)));
      await tester.pump(const Duration(milliseconds: 16));

      expect(celebrationPhrase(tester), '+10 pontos');
      expect(celebrationParticles, findsNothing);
      expect(vibrations(), 1);

      await _finish(tester);
      expect(vibrations(), 1);
    });

    // REQ-080: the celebration is shown only to the signed-in member: the board signed in sees 0 celebrations
    testWidgets('should not check nor celebrate for the board', (tester) async {
      final attendances = FakeMemberAttendanceRepository()..attendances = [_approved('a1', 10)];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      await _openApp(tester, _session(attendances: attendances, seen: seen));
      await _leaveAndComeBack(tester);

      expect(attendances.listCalls, 0);
      expect(seen.saved, isEmpty);
      expect(celebrationBand, findsNothing);
      await _finish(tester);
    });

    // REQ-080: the celebration is shown only to the signed-in member: without login, 0 celebrations
    testWidgets('should not check nor celebrate without login', (tester) async {
      final attendances = FakeMemberAttendanceRepository()..attendances = [_approved('a1', 10)];
      final seen = FakeSeenApprovalRepository(seen: {'joao': {}});

      await _openApp(tester, _session(attendances: attendances, seen: seen, signedIn: false, access: _joao));
      await _leaveAndComeBack(tester);

      expect(attendances.listCalls, 0);
      expect(seen.saved, isEmpty);
      expect(celebrationBand, findsNothing);
      await _finish(tester);
    });
  });

  group('LionsClubPointsApp', () {
    // REQ-080: the celebration lives for the whole session, over every screen of the app
    testWidgets('should place the celebration host around every screen', (tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(body: Text('tela')),
          ),
        ],
      );
      addTearDown(router.dispose);
      final container = ProviderContainer(
        overrides: [
          appRouterProvider.overrideWithValue(router),
          telemetryIdentitySyncProvider.overrideWith((ref) {}),
          isSignedInProvider.overrideWithValue(false),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(UncontrolledProviderScope(container: container, child: const LionsClubPointsApp()));
      await tester.pump();

      expect(find.byType(ApprovalCelebrationHost), findsOneWidget);
      expect(find.descendant(of: find.byType(ApprovalCelebrationHost), matching: find.text('tela')), findsOneWidget);
    });
  });
}
