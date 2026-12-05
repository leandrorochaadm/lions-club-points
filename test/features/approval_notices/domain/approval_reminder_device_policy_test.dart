import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/approval_reminder_device_policy.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/reminder_subscription_error.dart';

void _expectRefusal(DeviceKind device, {required bool isStandalone, ReminderSubscriptionError? refusal}) {
  expect(ApprovalReminderDevicePolicy.refusalFor(device: device, isStandalone: isStandalone), refusal);
  expect(ApprovalReminderDevicePolicy.canEnable(device: device, isStandalone: isStandalone), refusal == null);
}

void main() {
  group('ApprovalReminderDevicePolicy', () {
    // REQ-039: an iPhone opened from the home screen can turn the reminder on
    test('should allow an iPhone on the home screen', () {
      _expectRefusal(DeviceKind.iPhone, isStandalone: true);
    });

    // REQ-039: an iPhone outside the home screen needs the app there first
    test('should ask for the home screen on an iPhone in the browser', () {
      _expectRefusal(DeviceKind.iPhone, isStandalone: false, refusal: ReminderSubscriptionError.needsHomeScreen);
    });

    // REQ-039: an Android phone in the browser, outside the home screen, can turn the reminder on
    test('should allow an Android phone in the browser', () {
      _expectRefusal(DeviceKind.androidPhone, isStandalone: false);
    });

    // REQ-039: an Android phone opened from the home screen can turn the reminder on
    test('should allow an Android phone on the home screen', () {
      _expectRefusal(DeviceKind.androidPhone, isStandalone: true);
    });

    // REQ-039: the reminder goes only to a phone: a computer is refused, installed or not
    test('should refuse a device that is not a phone, installed or not', () {
      _expectRefusal(DeviceKind.other, isStandalone: false, refusal: ReminderSubscriptionError.notPhone);
      _expectRefusal(DeviceKind.other, isStandalone: true, refusal: ReminderSubscriptionError.notPhone);
    });
  });
}
