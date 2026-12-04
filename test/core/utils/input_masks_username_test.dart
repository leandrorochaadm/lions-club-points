import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/utils/input_masks.dart';

String _format(String raw) => Masks.phoneOrUsername
    .formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(
        text: raw,
        selection: TextSelection.collapsed(offset: raw.length),
      ),
    )
    .text;

void main() {
  group('Masks.phoneOrUsername', () {
    // REQ-072: the sign in field keeps "secretario.jp" as typed and still masks the WhatsApp number
    test('should keep letters and mask digits only', () {
      expect(_format('secretario.jp'), 'secretario.jp');
      expect(_format('69999990003'), '(69) 99999-0003');
      expect(_format('+55 69 99999-0001'), '(55) 69999-9900');
    });
  });
}
