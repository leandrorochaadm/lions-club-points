import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access_deletion_outcome.dart';

void main() {
  group('MemberAccessDeletionOutcome', () {
    // REQ-033: the answer of the database to a deletion is read by enum
    test('should read the deletion outcome from the database text', () {
      expect(MemberAccessDeletionOutcome.fromApi('deleted'), MemberAccessDeletionOutcome.deleted);
      expect(MemberAccessDeletionOutcome.fromApi('no_access'), MemberAccessDeletionOutcome.noAccess);
      expect(MemberAccessDeletionOutcome.deleted.apiValue, 'deleted');
      expect(MemberAccessDeletionOutcome.noAccess.apiValue, 'no_access');
      expect(() => MemberAccessDeletionOutcome.fromApi('x'), throwsFormatException);
    });
  });
}
