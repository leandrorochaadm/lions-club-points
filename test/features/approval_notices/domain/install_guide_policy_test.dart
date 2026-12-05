import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/install_guide_policy.dart';

bool _shouldShow(DeviceKind device, {bool isStandalone = false, bool alreadySeen = false}) =>
    InstallGuidePolicy.shouldShow(device: device, isStandalone: isStandalone, alreadySeen: alreadySeen);

void main() {
  group('InstallGuidePolicy.shouldShow', () {
    // REQ-040: the president enters for the first time on an iPhone: 1 install guide shown
    test('should show on the first entry on an iPhone', () {
      expect(_shouldShow(DeviceKind.iPhone), isTrue);
    });

    // REQ-040: the president enters for the second time on the same iPhone: 0 install guides
    test('should not show on the second entry on the same iPhone', () {
      expect(_shouldShow(DeviceKind.iPhone, alreadySeen: true), isFalse);
    });

    // REQ-040: the app was opened from the iPhone home screen: no install guide
    test('should not show on an iPhone opened from the home screen', () {
      expect(_shouldShow(DeviceKind.iPhone, isStandalone: true), isFalse);
    });

    // REQ-040: opened from the home screen and already seen: no install guide
    test('should not show on an iPhone opened from the home screen that already saw it', () {
      expect(_shouldShow(DeviceKind.iPhone, isStandalone: true, alreadySeen: true), isFalse);
    });

    // REQ-040: the secretary enters for the first time on an Android phone: 0 install guides
    test('should not show on an Android phone', () {
      expect(_shouldShow(DeviceKind.androidPhone), isFalse);
    });

    // REQ-040: an Android phone never shows the guide, whatever the other conditions
    test('should not show on an Android phone in any other condition', () {
      expect(_shouldShow(DeviceKind.androidPhone, alreadySeen: true), isFalse);
      expect(_shouldShow(DeviceKind.androidPhone, isStandalone: true), isFalse);
      expect(_shouldShow(DeviceKind.androidPhone, isStandalone: true, alreadySeen: true), isFalse);
    });

    // REQ-040: a computer or tablet shows no install guide
    test('should not show on other devices', () {
      expect(_shouldShow(DeviceKind.other), isFalse);
      expect(_shouldShow(DeviceKind.other, alreadySeen: true), isFalse);
      expect(_shouldShow(DeviceKind.other, isStandalone: true), isFalse);
      expect(_shouldShow(DeviceKind.other, isStandalone: true, alreadySeen: true), isFalse);
    });
  });
}
