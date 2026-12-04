import 'package:equatable/equatable.dart';
import 'package:lions_club_points/features/access_link/data/models/access_link_model.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';

/// A `member_access_links` row.
class AccessLinkHistoryEntryModel extends Equatable {
  const AccessLinkHistoryEntryModel({required this.link, required this.holdsAccess});

  factory AccessLinkHistoryEntryModel.fromJson(Map<String, dynamic> json) {
    final holdsAccess = json[holdsAccessColumn];
    if (holdsAccess is! bool) {
      throw const FormatException('Access link history row without a boolean holds_access');
    }
    return AccessLinkHistoryEntryModel(link: AccessLinkModel.fromJson(json), holdsAccess: holdsAccess);
  }

  static const String holdsAccessColumn = 'holds_access';

  final AccessLinkModel link;
  final bool holdsAccess;

  @override
  List<Object?> get props => [link, holdsAccess];

  AccessLinkHistoryEntry toEntity() => AccessLinkHistoryEntry(link: link.toEntity(), holdsAccess: holdsAccess);
}
