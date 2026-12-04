import 'package:lions_club_points/core/strings.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';

extension AccessLinkStatusLabel on AccessLinkStatus {
  String get historyLabel => switch (this) {
    AccessLinkStatus.active => S.accessLinkStatusActive,
    AccessLinkStatus.used => S.accessLinkStatusUsed,
    AccessLinkStatus.expired => S.accessLinkStatusExpired,
    AccessLinkStatus.revoked => S.accessLinkStatusRevoked,
  };
}
