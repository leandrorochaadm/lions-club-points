import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_sign_in_notice.dart';
import 'package:lions_club_points/features/membership_request/presentation/membership_request_sign_in_notice_label.dart';

void main() {
  group('MembershipRequestSignInNotice rejected label', () {
    // REQ-003: a rejected request is told with the rejected request notice
    test('should tell that the request was rejected', () {
      expect(
        MembershipRequestSignInNotice.rejected.label,
        'Seu cadastro foi recusado. Fale com a diretoria do seu clube.',
      );
    });
  });
}
