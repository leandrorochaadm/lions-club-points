import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/approval_notices/data/device/device_kind_parser.dart';
import 'package:lions_club_points/features/approval_notices/domain/entities/device_kind.dart';

void main() {
  group('deviceKindFromUserAgent', () {
    // REQ-040: an iPhone with Safari is an iPhone
    test('should read Safari on an iPhone as iPhone', () {
      const userAgent =
          'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Mobile/15E148 Safari/604.1';

      expect(deviceKindFromUserAgent(userAgent), DeviceKind.iPhone);
    });

    // REQ-040: an iPhone with Chrome is an iPhone
    test('should read Chrome on an iPhone as iPhone', () {
      const userAgent =
          'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) CriOS/126.0.6478.54 Mobile/15E148 Safari/604.1';

      expect(deviceKindFromUserAgent(userAgent), DeviceKind.iPhone);
    });

    // REQ-040: an Android phone is an Android phone
    test('should read an Android phone as androidPhone', () {
      const userAgent =
          'Mozilla/5.0 (Linux; Android 14; SM-A546E) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36';

      expect(deviceKindFromUserAgent(userAgent), DeviceKind.androidPhone);
    });

    // REQ-040: an Android tablet is not a phone
    test('should read an Android tablet as other', () {
      const userAgent =
          'Mozilla/5.0 (Linux; Android 14; SM-X710) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36';

      expect(deviceKindFromUserAgent(userAgent), DeviceKind.other);
    });

    // REQ-040: an iPad is not an iPhone
    test('should read an iPad as other', () {
      const userAgent =
          'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.5 Safari/605.1.15';

      expect(deviceKindFromUserAgent(userAgent), DeviceKind.other);
    });

    // REQ-040: a computer is not a phone
    test('should read Chrome on Windows as other', () {
      const userAgent =
          'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Safari/537.36';

      expect(deviceKindFromUserAgent(userAgent), DeviceKind.other);
    });

    // REQ-040: an empty user agent is not a phone
    test('should read an empty user agent as other', () {
      const userAgent = '';

      expect(deviceKindFromUserAgent(userAgent), DeviceKind.other);
    });
  });
}
