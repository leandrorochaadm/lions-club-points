import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/approval_reminder_device_policy.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/reminder_subscription_error.dart';
import 'package:lions_club_points/features/approval_notices/domain/repositories/approval_reminder_subscription_repository.dart';

class EnableApprovalReminders {
  const EnableApprovalReminders(this._repository);

  final ApprovalReminderSubscriptionRepository _repository;

  // REQ-039: a device that cannot receive the reminder is refused before anything is called
  Future<Result<ReminderSubscriptionError?>> call({required DeviceKind device, required bool isStandalone}) async {
    final refusal = ApprovalReminderDevicePolicy.refusalFor(device: device, isStandalone: isStandalone);
    if (refusal != null) return Result.success(refusal);
    return _repository.enable();
  }
}
