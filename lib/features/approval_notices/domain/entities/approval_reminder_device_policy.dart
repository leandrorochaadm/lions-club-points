import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/reminder_subscription_error.dart';

/// Which devices can receive the reminder of the pending approvals.
// REQ-039
abstract final class ApprovalReminderDevicePolicy {
  /// Why this device cannot receive the reminder, or `null` when it can.
  static ReminderSubscriptionError? refusalFor({required DeviceKind device, required bool isStandalone}) {
    // The reminder goes only to a phone.
    if (!device.isPhone) return ReminderSubscriptionError.notPhone;
    // An iPhone only receives it when the app is opened from the home screen.
    if (device == DeviceKind.iPhone && !isStandalone) return ReminderSubscriptionError.needsHomeScreen;
    return null;
  }

  static bool canEnable({required DeviceKind device, required bool isStandalone}) =>
      refusalFor(device: device, isStandalone: isStandalone) == null;
}
