import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/reminder_subscription_error.dart';
import 'package:lions_club_points/features/approval_notices/domain/repositories/approval_reminder_subscription_repository.dart';

class FakeApprovalReminderSubscriptionRepository implements ApprovalReminderSubscriptionRepository {
  int enableCalls = 0;
  int disableCalls = 0;
  int isEnabledCalls = 0;

  Result<ReminderSubscriptionError?> enableResult = const Result.success(null);
  Result<void> disableResult = const Result.success(null);
  Result<bool> isEnabledResult = const Result.success(false);

  /// When set, the answer of `enable` is held until the test completes it.
  Completer<Result<ReminderSubscriptionError?>>? held;

  @override
  Future<Result<ReminderSubscriptionError?>> enable() {
    enableCalls++;
    return held?.future ?? Future.value(enableResult);
  }

  @override
  Future<Result<void>> disable() async {
    disableCalls++;
    return disableResult;
  }

  @override
  Future<Result<bool>> isEnabled() async {
    isEnabledCalls++;
    return isEnabledResult;
  }
}
