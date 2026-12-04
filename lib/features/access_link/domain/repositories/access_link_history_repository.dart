import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_removal_outcome.dart';

/// The previous access links of a member and the removal of the access they created.
abstract interface class AccessLinkHistoryRepository {
  Future<Result<List<AccessLinkHistoryEntry>>> ofMember(String memberId);

  Future<Result<AccessRemovalOutcome>> removeAccess(String linkId);
}
