import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_repository.dart';

class AccessLinkRepositoryImpl implements AccessLinkRepository {
  const AccessLinkRepositoryImpl(this._remote);

  final AccessLinkRemoteDataSource _remote;

  @override
  Future<Result<IssuedAccessLink>> issue(String memberId) => guard(() => _remote.issue(memberId));
}
