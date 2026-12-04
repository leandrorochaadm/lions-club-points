import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';

part 'access_link.freezed.dart';

/// An access link as the board sees it, without the token or its hash.
@freezed
abstract class AccessLink with _$AccessLink {
  const AccessLink._();

  const factory AccessLink({
    required String id,
    required String clubId,
    required String memberId,
    required DateTime createdAt,
    DateTime? usedAt,
    String? usedWhatsApp,
    DateTime? revokedAt,
  }) = _AccessLink;

  /// REQ-048: how long a link is valid after being issued.
  static const Duration validity = Duration(hours: 24);

  DateTime get expiresAt => createdAt.add(validity);

  /// REQ-048: a link works once and for 24 hours; at the 24th hour it is already expired.
  AccessLinkStatus statusAt(DateTime now) {
    if (usedAt != null) return AccessLinkStatus.used;
    if (revokedAt != null) return AccessLinkStatus.revoked;
    return now.isBefore(expiresAt) ? AccessLinkStatus.active : AccessLinkStatus.expired;
  }

  /// REQ-049: only an active link can be canceled.
  bool canRevokeAt(DateTime now) => statusAt(now) == AccessLinkStatus.active;
}
