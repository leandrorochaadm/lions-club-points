import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';

abstract interface class AccessLinkPreviewRepository {
  /// Status of the link of [token], or `null` for an unknown token.
  Future<Result<AccessLinkStatus?>> preview(String token);
}
