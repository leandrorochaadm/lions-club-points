import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_repository.dart';

/// Issues the access link of a member.
class IssueAccessLink {
  const IssueAccessLink(this._repository);

  final AccessLinkRepository _repository;

  // REQ-047: the server decides whether the member belongs to the club of the board.
  Future<Result<IssuedAccessLink>> call(String memberId) => _repository.issue(memberId);
}
