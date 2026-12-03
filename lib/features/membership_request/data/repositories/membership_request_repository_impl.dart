import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/data/datasources/membership_request_remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_outcome.dart';
import 'package:lions_club_points/features/membership_request/domain/repositories/membership_request_repository.dart';

class MembershipRequestRepositoryImpl implements MembershipRequestRepository {
  const MembershipRequestRepositoryImpl(this._remote);

  final MembershipRequestRemoteDataSource _remote;

  @override
  Future<Result<MembershipRequestOutcome>> submit({
    required String clubId,
    required String fullName,
    required String whatsApp,
    required String password,
  }) => guard(() => _remote.submit(clubId: clubId, fullName: fullName, whatsApp: whatsApp, password: password));
}
