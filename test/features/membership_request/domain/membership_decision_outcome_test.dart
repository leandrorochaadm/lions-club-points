import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_outcome.dart';

void main() {
  group('MembershipDecisionOutcome', () {
    // REQ-037: the answers of the decision functions are read from and written as the database spelling
    test('should convert the database values both ways', () {
      expect(MembershipDecisionOutcome.fromApi('decided'), MembershipDecisionOutcome.decided);
      expect(MembershipDecisionOutcome.fromApi('already_decided'), MembershipDecisionOutcome.alreadyDecided);
      expect(MembershipDecisionOutcome.decided.apiValue, 'decided');
      expect(MembershipDecisionOutcome.alreadyDecided.apiValue, 'already_decided');
    });

    // REQ-037: an unknown answer is refused
    test('should throw a FormatException for an unknown value', () {
      expect(() => MembershipDecisionOutcome.fromApi('whatever'), throwsFormatException);
    });
  });
}
