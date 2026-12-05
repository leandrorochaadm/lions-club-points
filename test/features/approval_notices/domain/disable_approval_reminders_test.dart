import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/approval_notices/domain/usecases/disable_approval_reminders.dart';

import '../../../helpers/approval_reminder_subscription_fakes.dart';

void main() {
  group('DisableApprovalReminders', () {
    // REQ-039: turning the reminder off removes the subscription of this device
    test('should disable on the repository', () async {
      final repository = FakeApprovalReminderSubscriptionRepository();

      final result = await DisableApprovalReminders(repository)();

      expect(result.isSuccess, isTrue);
      expect(repository.disableCalls, 1);
    });

    // REQ-039: without internet turning the reminder off gives the failure back
    test('should return the failure of the repository', () async {
      final repository = FakeApprovalReminderSubscriptionRepository()
        ..disableResult = const Result.failure(NetworkFailure());

      final result = await DisableApprovalReminders(repository)();

      expect(result.failureOrNull, isA<NetworkFailure>());
    });
  });
}
