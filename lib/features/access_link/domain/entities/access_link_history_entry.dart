import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';

part 'access_link_history_entry.freezed.dart';

/// A previous access link of a member, as the board sees it.
@freezed
abstract class AccessLinkHistoryEntry with _$AccessLinkHistoryEntry {
  const AccessLinkHistoryEntry._();

  const factory AccessLinkHistoryEntry({required AccessLink link, required bool holdsAccess}) = _AccessLinkHistoryEntry;

  /// REQ-050: only the used link that holds the current access can remove it.
  bool get canRemoveAccess => link.usedAt != null && holdsAccess;
}
