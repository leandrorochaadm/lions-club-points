import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/core/ui/keys.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/reminder_subscription_error.dart';
import 'package:lions_club_points/features/approval_notices/presentation/providers/approval_reminder_subscription_providers.dart';
import 'package:lions_club_points/features/approval_notices/presentation/providers/device_environment_providers.dart';
import 'package:lions_club_points/features/approval_notices/presentation/widgets/approval_reminder_opt_in_card.dart';
import 'package:tekton_core/tekton_core.dart' show StaggeredEntrance;

import '../../../helpers/approval_reminder_subscription_fakes.dart';
import '../../../helpers/device_environment_fakes.dart';
import '../../../helpers/pump_app.dart';

final _card = find.byKey(ApprovalNoticesKeys.reminderOptInCard);
final _button = find.byKey(ApprovalNoticesKeys.reminderOptInButton);
final _error = find.byKey(ApprovalNoticesKeys.reminderOptInError);

/// Never answers whether the reminder is on: the card stays checking the device.
class _CheckingRepository extends FakeApprovalReminderSubscriptionRepository {
  final answer = Completer<Result<bool>>();

  @override
  Future<Result<bool>> isEnabled() {
    isEnabledCalls++;
    return answer.future;
  }
}

FakeDeviceEnvironment _androidPhone() => FakeDeviceEnvironment(kind: DeviceKind.androidPhone);

Future<void> _pumpCard(
  WidgetTester tester,
  FakeApprovalReminderSubscriptionRepository repository, {
  FakeDeviceEnvironment? device,
  bool reduceMotion = false,
}) async {
  await pumpApp(
    tester,
    Builder(
      builder: (context) => MediaQuery(
        data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
        child: const Scaffold(body: Column(children: [ApprovalReminderOptInCard()])),
      ),
    ),
    container: ProviderContainer(
      retry: (_, _) => null,
      overrides: [
        deviceEnvironmentProvider.overrideWithValue(device ?? _androidPhone()),
        approvalReminderSubscriptionRepositoryProvider.overrideWithValue(repository),
      ],
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapEnable(WidgetTester tester) async {
  await tester.tap(_button);
  await tester.pumpAndSettle();
}

void _expectErrorInsideCard(String message) {
  expect(find.descendant(of: _card, matching: _error), findsOneWidget);
  expect(find.descendant(of: _error, matching: find.text(message), matchRoot: true), findsOneWidget);
  expect(_button, findsOneWidget);
}

void main() {
  group('ApprovalReminderOptInCard', () {
    // REQ-039: board on an Android phone (browser) without the reminder: card "Avisos no celular" and "Ativar avisos"
    testWidgets('should show the card on an Android phone without the reminder', (tester) async {
      final repository = FakeApprovalReminderSubscriptionRepository();

      await _pumpCard(tester, repository);

      expect(_card, findsOneWidget);
      expect(S.reminderOptInTitle, 'Avisos no celular');
      expect(S.reminderOptInBody, 'Receba um aviso quando houver presenças ou cadastros para aprovar.');
      expect(S.reminderOptInButton, 'Ativar avisos');
      expect(find.descendant(of: _card, matching: find.text(S.reminderOptInTitle)), findsOneWidget);
      expect(find.descendant(of: _card, matching: find.text(S.reminderOptInBody)), findsOneWidget);
      expect(find.descendant(of: _button, matching: find.text(S.reminderOptInButton)), findsOneWidget);
      expect(_error, findsNothing);
      expect(find.ancestor(of: _card, matching: find.byType(StaggeredEntrance)), findsOneWidget);
      expect(repository.enableCalls, 0);
    });

    // REQ-039: iPhone opened from the home screen without the reminder: card
    testWidgets('should show the card on an iPhone opened from the home screen', (tester) async {
      await _pumpCard(
        tester,
        FakeApprovalReminderSubscriptionRepository(),
        device: FakeDeviceEnvironment(kind: DeviceKind.iPhone, isStandalone: true),
      );

      expect(_card, findsOneWidget);
      expect(_button, findsOneWidget);
    });

    // REQ-039: the reminder is already on in this device: no card
    testWidgets('should hide the card when the reminder is already on', (tester) async {
      final repository = FakeApprovalReminderSubscriptionRepository()..isEnabledResult = const Result.success(true);

      await _pumpCard(tester, repository);

      expect(repository.isEnabledCalls, 1);
      expect(_card, findsNothing);
    });

    // REQ-039: computer: the repository is not called and there is no card
    testWidgets('should show nothing and not call the repository on a computer', (tester) async {
      final repository = FakeApprovalReminderSubscriptionRepository();

      await _pumpCard(tester, repository, device: FakeDeviceEnvironment());

      expect(_card, findsNothing);
      expect(repository.isEnabledCalls, 0);
    });

    // REQ-039: iPhone outside the home screen: the repository is not called and there is no card
    testWidgets('should show nothing on an iPhone outside the home screen', (tester) async {
      final repository = FakeApprovalReminderSubscriptionRepository();

      await _pumpCard(tester, repository, device: FakeDeviceEnvironment(kind: DeviceKind.iPhone));

      expect(_card, findsNothing);
      expect(repository.isEnabledCalls, 0);
    });

    // REQ-039: while checking whether the reminder is on: nothing on the screen
    testWidgets('should show nothing while checking the device', (tester) async {
      final repository = _CheckingRepository();

      await _pumpCard(tester, repository);

      expect(repository.isEnabledCalls, 1);
      expect(_card, findsNothing);
    });

    // REQ-039: checking whether the reminder is on fails: nothing on the screen
    testWidgets('should show nothing when the check fails', (tester) async {
      final repository = FakeApprovalReminderSubscriptionRepository()
        ..isEnabledResult = const Result.failure(NetworkFailure());

      await _pumpCard(tester, repository);

      expect(repository.isEnabledCalls, 1);
      expect(_card, findsNothing);
      expect(tester.takeException(), isNull);
    });

    // REQ-039: tap on "Ativar avisos" succeeds: the card goes away and "Avisos ativados." is shown
    testWidgets('should hide the card and confirm when the reminder turns on', (tester) async {
      final repository = FakeApprovalReminderSubscriptionRepository();
      await _pumpCard(tester, repository);

      await _tapEnable(tester);

      expect(repository.enableCalls, 1);
      expect(_card, findsNothing);
      expect(S.reminderOptInDone, 'Avisos ativados.');
      expect(find.text(S.reminderOptInDone), findsOneWidget);
    });

    // REQ-039: permission denied: "Os avisos estão bloqueados neste celular. Libere nas configurações." in the card
    testWidgets('should show the blocked message inside the card when permission is denied', (tester) async {
      final repository = FakeApprovalReminderSubscriptionRepository()
        ..enableResult = const Result.success(ReminderSubscriptionError.permissionDenied);
      await _pumpCard(tester, repository);

      await _tapEnable(tester);

      _expectErrorInsideCard('Os avisos estão bloqueados neste celular. Libere nas configurações.');
      expect(
        tester.widget<TextButton>(find.descendant(of: _button, matching: find.byType(TextButton))).onPressed,
        isNotNull,
      );
      expect(find.text(S.reminderOptInDone), findsNothing);
    });

    // REQ-039: browser without support or without the VAPID key: "Este celular não recebe avisos." in the card
    testWidgets('should show the unsupported message inside the card', (tester) async {
      final repository = FakeApprovalReminderSubscriptionRepository()
        ..enableResult = const Result.success(ReminderSubscriptionError.unsupported);
      await _pumpCard(tester, repository);

      await _tapEnable(tester);

      _expectErrorInsideCard('Este celular não recebe avisos.');
    });

    // REQ-039: the server says the person is not on the board: "Só a Diretoria recebe avisos." in the card
    testWidgets('should show the board-only message inside the card', (tester) async {
      final repository = FakeApprovalReminderSubscriptionRepository()
        ..enableResult = const Result.success(ReminderSubscriptionError.notBoard);
      await _pumpCard(tester, repository);

      await _tapEnable(tester);

      _expectErrorInsideCard('Só a Diretoria recebe avisos.');
    });

    // REQ-039: no internet or server error: the message of the failure in the card
    testWidgets('should show the failure message inside the card', (tester) async {
      final repository = FakeApprovalReminderSubscriptionRepository()
        ..enableResult = const Result.failure(NetworkFailure());
      await _pumpCard(tester, repository);

      await _tapEnable(tester);

      _expectErrorInsideCard(const NetworkFailure().message);
      expect(
        tester.widget<TextButton>(find.descendant(of: _button, matching: find.byType(TextButton))).onPressed,
        isNotNull,
      );
    });

    // REQ-039: double tap: enable is called once and the button is off with a loading indicator
    testWidgets('should call enable once when tapped twice', (tester) async {
      final held = Completer<Result<ReminderSubscriptionError?>>();
      final repository = FakeApprovalReminderSubscriptionRepository()..held = held;
      await _pumpCard(tester, repository);

      await tester.tap(_button);
      await tester.tap(_button);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(repository.enableCalls, 1);
      expect(
        tester.widget<TextButton>(find.descendant(of: _button, matching: find.byType(TextButton))).onPressed,
        isNull,
      );
      expect(find.descendant(of: _button, matching: find.byType(CircularProgressIndicator)), findsOneWidget);

      held.complete(const Result.success(null));
      await tester.pumpAndSettle();

      expect(repository.enableCalls, 1);
      expect(_card, findsNothing);
    });

    // REQ-039: trying again after an error clears the error and calls enable again; on success the card goes away
    testWidgets('should clear the error and enable on a second try', (tester) async {
      final repository = FakeApprovalReminderSubscriptionRepository()
        ..enableResult = const Result.success(ReminderSubscriptionError.permissionDenied);
      await _pumpCard(tester, repository);
      await _tapEnable(tester);
      expect(_error, findsOneWidget);

      final held = Completer<Result<ReminderSubscriptionError?>>();
      repository.held = held;
      await tester.tap(_button);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text(S.reminderPermissionDenied), findsNothing);

      held.complete(const Result.success(null));
      await tester.pumpAndSettle();

      expect(repository.enableCalls, 2);
      expect(_card, findsNothing);
    });

    // REQ-039: with reduce motion on, the card shows and goes away without errors
    testWidgets('should show and hide the card with reduced motion', (tester) async {
      await _pumpCard(tester, FakeApprovalReminderSubscriptionRepository(), reduceMotion: true);

      expect(_card, findsOneWidget);
      expect(
        find.descendant(of: find.byType(ApprovalReminderOptInCard), matching: find.byType(AnimatedSize)),
        findsNothing,
      );

      await _tapEnable(tester);

      expect(_card, findsNothing);
      expect(tester.takeException(), isNull);
    });
  });
}
