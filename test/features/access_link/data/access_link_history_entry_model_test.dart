import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/access_link/data/models/access_link_history_entry_model.dart';
import 'package:lions_club_points/features/access_link/data/models/access_link_model.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';

/// A `member_access_links` row: João's link used at 9h00 of 03/12 with (69) 97777-0009.
Map<String, dynamic> _row({Object? holdsAccess = true}) => {
  'id': 'l-used',
  'club_id': 'club-modelo',
  'member_id': 'm-joao',
  'created_at': '2026-12-03T11:00:00+00:00',
  'used_at': '2026-12-03T12:00:00+00:00',
  'used_whatsapp': '69977770009',
  'revoked_at': null,
  'holds_access': ?holdsAccess,
};

void main() {
  group('AccessLinkHistoryEntryModel', () {
    // REQ-050: João's link used at 9h00 of 03/12 with (69) 97777-0009 keeps the day and the WhatsApp
    test('should read a history row into the entity', () {
      final entry = AccessLinkHistoryEntryModel.fromJson(_row()).toEntity();

      expect(
        entry,
        AccessLinkHistoryEntry(
          link: AccessLink(
            id: 'l-used',
            clubId: 'club-modelo',
            memberId: 'm-joao',
            createdAt: DateTime.utc(2026, 12, 3, 11),
            usedAt: DateTime.utc(2026, 12, 3, 12),
            usedWhatsApp: '69977770009',
          ),
          holdsAccess: true,
        ),
      );
    });

    // REQ-050: a row that does not say whether the link holds the access is refused
    test('should refuse a row without a boolean holds_access', () {
      expect(() => AccessLinkHistoryEntryModel.fromJson(_row(holdsAccess: null)), throwsFormatException);
      expect(() => AccessLinkHistoryEntryModel.fromJson(_row(holdsAccess: 'true')), throwsFormatException);
    });

    // REQ-050: two readings of the same row are the same model
    test('should compare models by value', () {
      final model = AccessLinkHistoryEntryModel.fromJson(_row());
      final link = AccessLinkModel.fromJson(_row());

      expect(AccessLinkHistoryEntryModel.holdsAccessColumn, 'holds_access');
      expect(model, AccessLinkHistoryEntryModel(link: link, holdsAccess: true));
      expect(model.hashCode, AccessLinkHistoryEntryModel(link: link, holdsAccess: true).hashCode);
      expect(model, isNot(AccessLinkHistoryEntryModel(link: link, holdsAccess: false)));
      expect(
        model,
        isNot(
          AccessLinkHistoryEntryModel(link: AccessLinkModel.fromJson({..._row(), 'id': 'l-other'}), holdsAccess: true),
        ),
      );
    });
  });
}
