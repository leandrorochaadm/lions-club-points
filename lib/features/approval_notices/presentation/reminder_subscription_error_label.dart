import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/reminder_subscription_error.dart';

/// Screen text of each reason why the reminder was not turned on.
// REQ-039
extension ReminderSubscriptionErrorLabel on ReminderSubscriptionError {
  String get label => switch (this) {
    ReminderSubscriptionError.notPhone => S.reminderNotPhone,
    ReminderSubscriptionError.needsHomeScreen => S.reminderNeedsHomeScreen,
    ReminderSubscriptionError.unsupported => S.reminderUnsupported,
    ReminderSubscriptionError.permissionDenied => S.reminderPermissionDenied,
    ReminderSubscriptionError.notBoard => S.reminderNotBoard,
  };
}
