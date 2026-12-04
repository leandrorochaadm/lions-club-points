import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/admin_access_link_repository.dart';

/// The link of the secretary, as the platform admin gets it right after issuing.
IssuedAccessLink secretaryIssuedLink() => IssuedAccessLink(
  link: AccessLink(id: 'l-sec', clubId: 'c1', memberId: 'm-sec', createdAt: DateTime.utc(2026, 12, 4, 13)),
  token: 'tok-sec',
);

class FakeAdminAccessLinkRepository implements AdminAccessLinkRepository {
  final List<({String clubId, String memberId})> issued = [];

  Result<IssuedAccessLink> issueResult = Result.success(secretaryIssuedLink());

  /// When set, the answer is held until the test completes it.
  Completer<Result<IssuedAccessLink>>? held;

  @override
  Future<Result<IssuedAccessLink>> issue({required String clubId, required String memberId}) {
    issued.add((clubId: clubId, memberId: memberId));
    return held?.future ?? Future.value(issueResult);
  }
}
