import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_revoke_error.dart';

extension AccessLinkRevokeErrorLabel on AccessLinkRevokeError {
  String get label => switch (this) {
    // REQ-049
    AccessLinkRevokeError.notActive => S.accessLinkNotActive,
  };
}
