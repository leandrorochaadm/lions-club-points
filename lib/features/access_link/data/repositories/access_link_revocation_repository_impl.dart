import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_revoke_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_revocation_repository.dart';

class AccessLinkRevocationRepositoryImpl implements AccessLinkRevocationRepository {
  const AccessLinkRevocationRepositoryImpl(this._remote);

  final AccessLinkRemoteDataSource _remote;

  @override
  Future<Result<AccessLinkRevokeOutcome>> revoke(String linkId) => guard(() => _remote.revoke(linkId));
}
