import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/approval_notices/data/web_push/vapid_key.dart';

void main() {
  group('vapidKeyBytes', () {
    // An uncompressed P-256 public key: the 0x04 mark followed by 64 bytes, with values that need `-` and `_`.
    final bytes = <int>[0x04, 0xef, 0xbe, 0xfb, 0xff, 0xff, 0xff, for (var i = 0; i < 58; i++) i];
    final padded = base64Url.encode(bytes);
    final unpadded = padded.replaceAll('=', '');

    // REQ-039: the public key of the build, base64url without padding, becomes its 65 bytes
    test('should decode a key without padding', () {
      expect(unpadded, isNot(padded));
      expect(unpadded, allOf(contains('-'), contains('_')));

      expect(vapidKeyBytes(unpadded), hasLength(65));
      expect(vapidKeyBytes(unpadded), bytes);
    });

    // REQ-039: a key that already has the padding gives the same bytes
    test('should decode a key with padding', () {
      expect(vapidKeyBytes(padded), bytes);
    });
  });
}
