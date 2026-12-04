import 'package:freezed_annotation/freezed_annotation.dart';

part 'access_link.freezed.dart';

/// An access link as the board sees it, without the token or its hash.
@freezed
abstract class AccessLink with _$AccessLink {
  const factory AccessLink({
    required String id,
    required String clubId,
    required String memberId,
    required DateTime createdAt,
    DateTime? usedAt,
    String? usedWhatsApp,
    DateTime? revokedAt,
  }) = _AccessLink;
}
