import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_error.dart';
import 'package:lions_club_points/features/membership_request/presentation/membership_request_error_label.dart';

void main() {
  group('MembershipRequestErrorLabel WhatsApp in use', () {
    // REQ-012: Maria asks to sign up with (69) 99999-0001, which belongs to João's access: 1 number in use notice
    test('should explain the WhatsApp in use', () {
      expect(MembershipRequestError.whatsAppInUse.label, S.whatsAppInUse);
      expect(
        MembershipRequestError.whatsAppInUse.label,
        'Este WhatsApp já está em uso. Use outro número ou fale com a diretoria.',
      );
    });
  });
}
