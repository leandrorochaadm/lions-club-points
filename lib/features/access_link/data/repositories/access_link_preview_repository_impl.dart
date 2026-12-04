import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_preview_repository.dart';

class AccessLinkPreviewRepositoryImpl implements AccessLinkPreviewRepository {
  const AccessLinkPreviewRepositoryImpl(this._remote);

  final AccessLinkRemoteDataSource _remote;

  @override
  Future<Result<AccessLinkStatus?>> preview(String token) => guard(() => _remote.preview(token));
}
