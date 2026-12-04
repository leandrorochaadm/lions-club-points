import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/admin_issue_access_link.dart';

import '../../../helpers/admin_access_link_fakes.dart';

void main() {
  group('AdminIssueAccessLink', () {
    // REQ-072: the platform admin generates the access link of the secretary: club and member go to the repository
    test('should forward the club and the member to the repository', () async {
      final repository = FakeAdminAccessLinkRepository();

      final result = await AdminIssueAccessLink(repository)(clubId: 'c1', memberId: 'm-sec');

      expect(repository.issued, [(clubId: 'c1', memberId: 'm-sec')]);
      expect(result, Result<IssuedAccessLink>.success(secretaryIssuedLink()));
    });
  });
}
