import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';

void main() {
  group('DeviceKind.isPhone', () {
    // REQ-040: an iPhone is a phone
    test('should be true for an iPhone', () {
      expect(DeviceKind.iPhone.isPhone, isTrue);
    });

    // REQ-040: an Android phone is a phone
    test('should be true for an Android phone', () {
      expect(DeviceKind.androidPhone.isPhone, isTrue);
    });

    // REQ-040: a computer or tablet is not a phone
    test('should be false for other devices', () {
      expect(DeviceKind.other.isPhone, isFalse);
    });
  });
}
