import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/location/domain/entities/zip_code.dart';

void main() {
  group('ZipCode', () {
    // REQ-101: a zip code with digits only, or with punctuation and spaces, keeps just its 8 digits
    test('should keep only the 8 digits when the input has punctuation', () {
      const expected = ZipCode(digits: '01001000');

      expect(ZipCode.tryParse('01001-000'), expected);
      expect(ZipCode.tryParse('01001000'), expected);
      expect(ZipCode.tryParse(' 01001.000 '), expected);
    });

    // REQ-101: only exactly 8 digits are a zip code; 7 and 9 digits are not
    test('should accept exactly 8 digits', () {
      expect(ZipCode.digitCount, 8);
      expect(ZipCode.tryParse('0100100'), isNull);
      expect(ZipCode.tryParse('01001000'), const ZipCode(digits: '01001000'));
      expect(ZipCode.tryParse('01001-0000'), isNull);
    });

    // REQ-101: two zip codes with the same digits are the same value
    test('should be equal by value', () {
      // Not const on purpose: canonicalized instances would be identical.
      final zipCode = ZipCode(digits: ['0100', '1000'].join());
      final same = ZipCode(digits: ['01001', '000'].join());

      expect(zipCode, same);
      expect(zipCode.hashCode, same.hashCode);
      expect(zipCode, isNot(const ZipCode(digits: '01001001')));
    });
  });
}
