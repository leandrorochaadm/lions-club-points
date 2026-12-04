import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/member_access/data/datasources/member_access_remote_data_source.dart';
import 'package:lions_club_points/features/member_access/domain/entities/member_access_deletion_outcome.dart';
import 'package:lions_club_points/features/member_access/domain/repositories/member_access_deletion_repository.dart';

class MemberAccessDeletionRepositoryImpl implements MemberAccessDeletionRepository {
  const MemberAccessDeletionRepositoryImpl(this._remote);

  final MemberAccessRemoteDataSource _remote;

  @override
  Future<Result<MemberAccessDeletionOutcome>> deleteMine() => guard(() => _remote.deleteMine());
}
