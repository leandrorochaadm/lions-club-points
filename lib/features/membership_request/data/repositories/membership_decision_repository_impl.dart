import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/data/datasources/membership_decision_remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_decision_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request.dart';
import 'package:lions_club_points/features/membership_request/domain/repositories/membership_decision_repository.dart';

class MembershipDecisionRepositoryImpl implements MembershipDecisionRepository {
  const MembershipDecisionRepositoryImpl(this._remote);

  final MembershipDecisionRemoteDataSource _remote;

  @override
  Future<Result<List<MembershipRequest>>> pending() => guard(() => _remote.pending());

  @override
  Future<Result<MembershipDecisionOutcome>> approve(String requestId) => guard(() => _remote.approve(requestId));

  @override
  Future<Result<MembershipDecisionOutcome>> reject(String requestId) => guard(() => _remote.reject(requestId));
}
