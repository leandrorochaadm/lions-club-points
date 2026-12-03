import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/member_access/data/datasources/member_access_remote_data_source.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access.dart';
import 'package:lions_club_points/features/member_access/domain/repositories/member_access_repository.dart';

class MemberAccessRepositoryImpl implements MemberAccessRepository {
  const MemberAccessRepositoryImpl(this._remote);

  final MemberAccessRemoteDataSource _remote;

  @override
  Future<Result<MemberAccess?>> mine() => guard(() => _remote.mine());
}
