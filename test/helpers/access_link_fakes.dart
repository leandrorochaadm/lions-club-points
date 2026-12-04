import 'dart:async';

import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_repository.dart';

/// The active link of João Silva, as the board gets it right after issuing.
IssuedAccessLink joaoIssuedLink() => IssuedAccessLink(
  link: AccessLink(id: 'l1', clubId: 'club-modelo', memberId: 'm-joao', createdAt: DateTime.utc(2026, 12, 3, 13)),
  token: 'tok-joao',
);

class FakeAccessLinkRepository implements AccessLinkRepository {
  final List<String> issued = [];

  Result<IssuedAccessLink> issueResult = Result.success(joaoIssuedLink());

  /// When set, the answer is held until the test completes it.
  Completer<Result<IssuedAccessLink>>? held;

  @override
  Future<Result<IssuedAccessLink>> issue(String memberId) {
    issued.add(memberId);
    return held?.future ?? Future.value(issueResult);
  }
}
