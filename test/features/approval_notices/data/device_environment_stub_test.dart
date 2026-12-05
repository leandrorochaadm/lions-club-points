import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/approval_notices/data/device/device_environment.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';

void main() {
  group('DeviceEnvironment outside the web', () {
    // REQ-040: outside the web the device is unknown and not opened from the home screen
    test('should be another device, not installed and without the guide seen', () {
      final environment = DeviceEnvironment();

      expect(environment.kind, DeviceKind.other);
      expect(environment.isStandalone, isFalse);
      expect(environment.installGuideSeen, isFalse);
    });

    // REQ-040: once marked, the install guide counts as seen
    test('should remember that the install guide was seen', () {
      final environment = DeviceEnvironment()..markInstallGuideSeen();

      expect(environment.installGuideSeen, isTrue);
    });
  });
}
