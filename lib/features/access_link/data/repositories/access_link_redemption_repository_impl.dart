import 'package:lions_club_points/core/error/guard.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/data/datasources/access_link_remote_data_source.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_redeem_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/repositories/access_link_redemption_repository.dart';

class AccessLinkRedemptionRepositoryImpl implements AccessLinkRedemptionRepository {
  const AccessLinkRedemptionRepositoryImpl(this._remote);

  final AccessLinkRemoteDataSource _remote;

  @override
  Future<Result<AccessLinkRedeemOutcome>> redeem({
    required String token,
    required String whatsApp,
    required String password,
  }) => guard(() => _remote.redeem(token: token, whatsApp: whatsApp, password: password));
}
