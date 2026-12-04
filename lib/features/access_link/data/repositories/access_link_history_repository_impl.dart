import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_removal_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_history_repository.dart';

class AccessLinkHistoryRepositoryImpl implements AccessLinkHistoryRepository {
  const AccessLinkHistoryRepositoryImpl(this._remote);

  final AccessLinkRemoteDataSource _remote;

  @override
  Future<Result<List<AccessLinkHistoryEntry>>> ofMember(String memberId) => guard(() => _remote.history(memberId));

  @override
  Future<Result<AccessRemovalOutcome>> removeAccess(String linkId) => guard(() => _remote.removeAccess(linkId));
}
