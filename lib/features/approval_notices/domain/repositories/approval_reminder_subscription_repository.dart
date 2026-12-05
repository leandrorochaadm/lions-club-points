import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/reminder_subscription_error.dart';

/// Subscription of the current device to the reminder of the pending approvals.
// REQ-039
abstract interface class ApprovalReminderSubscriptionRepository {
  /// Succeeds with `null` when the reminder was turned on, or with the reason why it was not.
  Future<Result<ReminderSubscriptionError?>> enable();

  Future<Result<void>> disable();

  Future<Result<bool>> isEnabled();
}
