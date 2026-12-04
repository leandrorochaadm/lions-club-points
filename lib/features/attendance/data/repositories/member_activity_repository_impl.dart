import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/attendance/data/datasources/member_activity_remote_data_source.dart';
import 'package:lions_club_points/features/attendance/domain/entities/member_activity.dart';
import 'package:lions_club_points/features/attendance/domain/repositories/member_activity_repository.dart';

class MemberActivityRepositoryImpl implements MemberActivityRepository {
  const MemberActivityRepositoryImpl(this._remote);

  final MemberActivityRemoteDataSource _remote;

  @override
  Future<Result<List<MemberActivity>>> list() => guard(() => _remote.list());
}
