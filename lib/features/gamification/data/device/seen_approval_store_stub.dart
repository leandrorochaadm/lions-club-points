import 'package:lions_club_points/features/gamification/domain/repositories/seen_approval_repository.dart';

/// The seen approved attendances outside the web: kept only in memory, apart by member.
// REQ-080
class SeenApprovalStore implements SeenApprovalRepository {
  SeenApprovalStore();

  final Map<String, Set<String>> _seen = {};

  @override
  Set<String>? seenOf(String memberId) => switch (_seen[memberId]) {
    final ids? => {...ids},
    null => null,
  };

  @override
  void save(String memberId, Set<String> ids) => _seen[memberId] = {...ids};
}
