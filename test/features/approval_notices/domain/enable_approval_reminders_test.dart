import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/reminder_subscription_error.dart';
import 'package:lions_club_points/features/approval_notices/domain/usecases/enable_approval_reminders.dart';

import '../../../helpers/approval_reminder_subscription_fakes.dart';

void main() {
  group('EnableApprovalReminders', () {
    late FakeApprovalReminderSubscriptionRepository repository;
    late EnableApprovalReminders enable;

    setUp(() {
      repository = FakeApprovalReminderSubscriptionRepository();
      enable = EnableApprovalReminders(repository);
    });

    // REQ-039: the president turns the reminder on from an Android phone
    test('should enable when device is an Android phone', () async {
      final result = await enable(device: DeviceKind.androidPhone, isStandalone: false);

      expect(result, const Success<ReminderSubscriptionError?>(null));
      expect(repository.enableCalls, 1);
    });

    // REQ-039: an iPhone opened from the home screen turns the reminder on
    test('should enable when device is an iPhone on the home screen', () async {
      final result = await enable(device: DeviceKind.iPhone, isStandalone: true);

      expect(result, const Success<ReminderSubscriptionError?>(null));
      expect(repository.enableCalls, 1);
    });

    // REQ-039: an iPhone outside the home screen is refused without calling anything
    test('should refuse without calling the repository when iPhone is not on the home screen', () async {
      final result = await enable(device: DeviceKind.iPhone, isStandalone: false);

      expect(result, const Success<ReminderSubscriptionError?>(ReminderSubscriptionError.needsHomeScreen));
      expect(repository.enableCalls, 0);
    });

    // REQ-039: the reminder goes only to a phone: a computer is refused without calling anything
    test('should refuse a computer even when installed', () async {
      for (final isStandalone in [false, true]) {
        final result = await enable(device: DeviceKind.other, isStandalone: isStandalone);

        expect(result, const Success<ReminderSubscriptionError?>(ReminderSubscriptionError.notPhone));
      }
      expect(repository.enableCalls, 0);
    });

    // REQ-039: what the repository answers on a phone reaches the caller
    test('should return the answer of the repository', () async {
      repository.enableResult = const Result.success(ReminderSubscriptionError.permissionDenied);

      expect(
        await enable(device: DeviceKind.androidPhone, isStandalone: true),
        const Success<ReminderSubscriptionError?>(ReminderSubscriptionError.permissionDenied),
      );

      repository.enableResult = const Result.failure(NetworkFailure());

      expect(
        await enable(device: DeviceKind.androidPhone, isStandalone: true),
        const Failed<ReminderSubscriptionError?>(NetworkFailure()),
      );
    });
  });
}
