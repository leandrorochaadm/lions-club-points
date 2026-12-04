import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/admin_access_link_repository.dart';

// REQ-072: the platform admin issues the access link of a board member.
class AdminIssueAccessLink {
  const AdminIssueAccessLink(this._repository);

  final AdminAccessLinkRepository _repository;

  Future<Result<IssuedAccessLink>> call({required String clubId, required String memberId}) =>
      _repository.issue(clubId: clubId, memberId: memberId);
}
