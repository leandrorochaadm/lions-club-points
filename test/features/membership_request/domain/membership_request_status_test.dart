import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';

void main() {
  group('MembershipRequestStatus', () {
    // REQ-010: the status of a membership request is read from the database spelling
    test('should convert the three statuses from and to the database value', () {
      const values = {
        'pending': MembershipRequestStatus.pending,
        'approved': MembershipRequestStatus.approved,
        'rejected': MembershipRequestStatus.rejected,
      };

      for (final MapEntry(key: raw, value: status) in values.entries) {
        expect(MembershipRequestStatus.fromApi(raw), status);
        expect(status.apiValue, raw);
      }
      expect(MembershipRequestStatus.values, hasLength(values.length));
    });

    // REQ-010: an unknown status from outside is refused
    test('should throw a FormatException for an unknown status', () {
      expect(() => MembershipRequestStatus.fromApi('canceled'), throwsFormatException);
    });
  });

  group('MembershipRequestOutcome', () {
    // REQ-010: the answer "submitted" means the request was sent
    test('should convert submitted from and to the database value', () {
      expect(MembershipRequestOutcome.fromApi('submitted'), MembershipRequestOutcome.submitted);
      expect(MembershipRequestOutcome.submitted.apiValue, 'submitted');
    });

    // REQ-010: an unknown answer from outside is refused
    test('should throw a FormatException for an unknown outcome', () {
      expect(() => MembershipRequestOutcome.fromApi('whatever'), throwsFormatException);
    });

    // REQ-011: the answer "duplicate_name" means the name is already taken in the Club
    test('should convert duplicate_name from and to the database value', () {
      expect(MembershipRequestOutcome.fromApi('duplicate_name'), MembershipRequestOutcome.duplicateName);
      expect(MembershipRequestOutcome.duplicateName.apiValue, 'duplicate_name');
    });
  });
}
