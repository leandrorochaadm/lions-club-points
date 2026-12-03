import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/auth/domain/password_policy.dart';

void main() {
  group('PasswordPolicy for the member access', () {
    // REQ-010: the password needs at least 8 characters
    test('should require at least 8 characters', () {
      expect(PasswordPolicy.memberMinLength, 8);
    });

    // REQ-010: password "abcdefg" with 7 characters is too short
    test('should refuse a password with 7 characters', () {
      expect(PasswordPolicy.isLongEnough('abcdefg'), isFalse);
    });

    // REQ-010: password "abcdefgh" with 8 characters is long enough
    test('should accept a password with 8 characters', () {
      expect(PasswordPolicy.isLongEnough('abcdefgh'), isTrue);
    });

    // REQ-010: password "abcdefghi" with 9 characters is long enough
    test('should accept a password with 9 characters', () {
      expect(PasswordPolicy.isLongEnough('abcdefghi'), isTrue);
    });

    // REQ-010: password "12345678" with 8 characters, only digits, is long enough
    test('should accept a password with only digits', () {
      expect(PasswordPolicy.isLongEnough('12345678'), isTrue);
    });

    // REQ-010: password "abcdefgh" repeated equal is confirmed
    test('should confirm equal passwords', () {
      expect(PasswordPolicy.confirms('abcdefgh', 'abcdefgh'), isTrue);
    });

    // REQ-010: password "abcdefgh" and repeated password "abcdefgx" are not confirmed
    test('should not confirm different passwords', () {
      expect(PasswordPolicy.confirms('abcdefgh', 'abcdefgx'), isFalse);
    });

    // REQ-010: the repeated password is compared exactly, spaces included
    test('should not confirm passwords that differ only by a space', () {
      expect(PasswordPolicy.confirms('abcdefgh', 'abcdefgh '), isFalse);
    });
  });
}
