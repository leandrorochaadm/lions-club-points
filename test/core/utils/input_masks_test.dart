import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/utils/input_masks.dart';

String _typeZipCode(String raw) => Masks.zipCode
    .formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(
        text: raw,
        selection: TextSelection.collapsed(offset: raw.length),
      ),
    )
    .text;

void main() {
  group('Masks.zipCode', () {
    // REQ-005: the typed zip code is shown as #####-###, ignoring a ninth digit
    test('should format zip code as #####-###', () {
      expect(_typeZipCode('76900000'), '76900-000');
      expect(_typeZipCode('769000001'), '76900-000');
    });

    test('should stay empty when there are no digits', () {
      expect(_typeZipCode(''), '');
      expect(_typeZipCode('abc'), '');
    });
  });
}
