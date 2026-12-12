import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/providers/supabase_providers.dart';
import 'package:lions_club_points/core/routing/app_routes.dart';
import 'package:lions_club_points/core/theme/app_theme.dart';
import 'package:lions_club_points/core/ui/sign_out.dart';
import 'package:lions_club_points/features/approval_notices/presentation/providers/approval_reminder_subscription_providers.dart';
import 'package:lions_club_points/features/auth/data/auth_repository.dart';

import '../../helpers/approval_reminder_subscription_fakes.dart';

const _signedInRoute = '/signed-in';
const _signOutButton = Key('test-sign-out');
const _entryScreen = 'entry screen';

class _FakeAuth implements AuthRepository {
  _FakeAuth(this.calls);

  final List<String> calls;

  @override
  Future<Result<void>> signOut() async {
    calls.add('signOut');
    return const Result<void>.success(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError('${invocation.memberName}');
}

/// Writes `disable` in the same list as the sign out, so the order can be checked.
class _RecordingReminders extends FakeApprovalReminderSubscriptionRepository {
  _RecordingReminders(this.calls);

  final List<String> calls;

  @override
  Future<Result<void>> disable() {
    calls.add('disable');
    return super.disable();
  }
}

/// `disable` never answers.
class _SilentReminders extends FakeApprovalReminderSubscriptionRepository {
  final answer = Completer<Result<void>>();

  @override
  Future<Result<void>> disable() {
    disableCalls++;
    return answer.future;
  }
}

/// The signed-in screen lives in its own route: `Routes.home` is the destination of the sign out.
Future<void> _pumpSignedIn(WidgetTester tester, ProviderContainer container) async {
  addTearDown(container.dispose);
  final router = GoRouter(
    initialLocation: _signedInRoute,
    routes: [
      GoRoute(
        path: _signedInRoute,
        builder: (context, state) => Scaffold(
          body: Consumer(
            builder: (context, ref, _) => TextButton(
              key: _signOutButton,
              onPressed: () => signOutAndGoHome(context, ref),
              child: const Text('Sair'),
            ),
          ),
        ),
      ),
      GoRoute(
        path: Routes.home,
        builder: (context, state) => const Scaffold(body: Text(_entryScreen)),
      ),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp.router(theme: LionsTheme.light, routerConfig: router),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  group('signOutAndGoHome', () {
    // REQ-039: signing out forgets the reminder of this device before ending the session, then goes to the entry screen
    testWidgets('should forget the reminder device before signing out', (tester) async {
      final calls = <String>[];
      await _pumpSignedIn(
        tester,
        ProviderContainer(
          retry: (_, _) => null,
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuth(calls)),
            approvalReminderSubscriptionRepositoryProvider.overrideWithValue(_RecordingReminders(calls)),
          ],
        ),
      );

      await tester.tap(find.byKey(_signOutButton));
      await tester.pumpAndSettle();

      expect(calls, ['disable', 'signOut']);
      expect(find.text(_entryScreen), findsOneWidget);
    });

    // REQ-039: forgetting the device fails: the session ends anyway
    testWidgets('should sign out even when forgetting the device fails', (tester) async {
      final calls = <String>[];
      final reminders = _RecordingReminders(calls)..disableResult = const Result.failure(NetworkFailure());
      await _pumpSignedIn(
        tester,
        ProviderContainer(
          retry: (_, _) => null,
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuth(calls)),
            approvalReminderSubscriptionRepositoryProvider.overrideWithValue(reminders),
          ],
        ),
      );

      await tester.tap(find.byKey(_signOutButton));
      await tester.pumpAndSettle();

      expect(calls, ['disable', 'signOut']);
      expect(find.text(_entryScreen), findsOneWidget);
    });

    // REQ-039: the reminder provider throws (no Supabase started): the session ends anyway
    testWidgets('should sign out even when the reminder provider throws', (tester) async {
      final calls = <String>[];
      await _pumpSignedIn(
        tester,
        ProviderContainer(
          retry: (_, _) => null,
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuth(calls)),
            disableApprovalRemindersProvider.overrideWith((ref) => throw StateError('Supabase not started')),
          ],
        ),
      );

      await tester.tap(find.byKey(_signOutButton));
      await tester.pumpAndSettle();

      expect(calls, ['signOut']);
      expect(find.text(_entryScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    // REQ-039: forgetting the device never answers: after 5 seconds the session ends anyway
    testWidgets('should sign out when forgetting the device times out', (tester) async {
      final calls = <String>[];
      final reminders = _SilentReminders();
      await _pumpSignedIn(
        tester,
        ProviderContainer(
          retry: (_, _) => null,
          overrides: [
            authRepositoryProvider.overrideWithValue(_FakeAuth(calls)),
            approvalReminderSubscriptionRepositoryProvider.overrideWithValue(reminders),
          ],
        ),
      );

      await tester.tap(find.byKey(_signOutButton));
      await tester.pump();

      expect(reminders.disableCalls, 1);
      expect(calls, isEmpty);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(calls, ['signOut']);
      expect(find.text(_entryScreen), findsOneWidget);
    });
  });
}
