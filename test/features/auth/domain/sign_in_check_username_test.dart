import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/auth/domain/sign_in_check.dart';
import 'package:lions_club_points/features/auth/domain/sign_in_error.dart';

void main() {
  group('SignInCheck with the old username of the board', () {
    // REQ-072: the secretary with no WhatsApp saved yet signs in with "secretario.jp": the text is accepted as typed
    test('should accept a login with letters as a username', () {
      expect(SignInCheck.isUsername('secretario.jp'), isTrue);
      expect(SignInCheck.login('secretario.jp'), isNull);
    });

    // REQ-072: the saved number (69) 99999-0003 is still checked as a WhatsApp, and needs the area code
    test('should check a login without letters as a WhatsApp', () {
      expect(SignInCheck.isUsername('(69) 99999-0003'), isFalse);
      expect(SignInCheck.login('(69) 99999-0003'), isNull);
      expect(SignInCheck.isUsername('999990001'), isFalse);
      expect(SignInCheck.login('999990001'), SignInError.whatsAppWithoutAreaCode);
    });
  });
}
