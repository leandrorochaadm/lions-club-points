import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/approval_notices/domain/repositories/approval_reminder_subscription_repository.dart';

class DisableApprovalReminders {
  const DisableApprovalReminders(this._repository);

  final ApprovalReminderSubscriptionRepository _repository;

  // REQ-039
  Future<Result<void>> call() => _repository.disable();
}
