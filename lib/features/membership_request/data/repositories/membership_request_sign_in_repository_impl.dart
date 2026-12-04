import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/membership_request/data/datasources/membership_request_remote_data_source.dart';
import 'package:lions_club_points/features/membership_request/domain/entities/membership_request_status.dart';
import 'package:lions_club_points/features/membership_request/domain/repositories/membership_request_sign_in_repository.dart';

class MembershipRequestSignInRepositoryImpl implements MembershipRequestSignInRepository {
  const MembershipRequestSignInRepositoryImpl(this._remote);

  final MembershipRequestRemoteDataSource _remote;

  @override
  Future<Result<MembershipRequestStatus?>> signInStatus({required String whatsApp, required String password}) =>
      guard(() => _remote.signInStatus(whatsApp: whatsApp, password: password));
}
