import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_error.dart';
import 'package:lions_club_points/features/membership_request/presentation/membership_decision_error_label.dart';

void main() {
  group('MembershipDecisionErrorLabel', () {
    test('should label alreadyDecided', () {
      expect(MembershipDecisionError.alreadyDecided.label, S.membershipRequestAlreadyDecided);
      expect(MembershipDecisionError.alreadyDecided.label, 'Este pedido já foi decidido. A lista foi atualizada.');
    });
  });
}
