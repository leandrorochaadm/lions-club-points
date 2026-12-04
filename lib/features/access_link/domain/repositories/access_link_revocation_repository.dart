import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_revoke_outcome.dart';

abstract interface class AccessLinkRevocationRepository {
  Future<Result<AccessLinkRevokeOutcome>> revoke(String linkId);
}
