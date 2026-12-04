import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_sign_in_notice.dart';
import 'package:lions_club_points/features/membership_request/presentation/membership_request_sign_in_notice_label.dart';

void main() {
  group('MembershipRequestSignInNotice label', () {
    // REQ-002: a request awaiting approval is told with the awaiting approval notice
    test('should tell that the request awaits the board approval', () {
      expect(
        MembershipRequestSignInNotice.pending.label,
        'Seu cadastro ainda está aguardando a aprovação da diretoria.',
      );
    });
  });
}
