import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_removal_outcome.dart';

AccessLink _link({DateTime? createdAt, DateTime? usedAt, String? usedWhatsApp, DateTime? revokedAt}) => AccessLink(
  id: 'l-used',
  clubId: 'club-modelo',
  memberId: 'm-joao',
  createdAt: createdAt ?? DateTime.utc(2026, 12, 3, 11),
  usedAt: usedAt,
  usedWhatsApp: usedWhatsApp,
  revokedAt: revokedAt,
);

/// João's link used at 9h00 of 03/12 (Brasília) with (69) 97777-0009.
AccessLink _usedLink() => _link(usedAt: DateTime.utc(2026, 12, 3, 12), usedWhatsApp: '69977770009');

void main() {
  group('AccessLinkHistoryEntry.canRemoveAccess', () {
    // REQ-050: João's link used at 9h00 of 03/12 with (69) 97777-0009 still holds the access: the board can remove it
    test('should allow removing the access held by a used link', () {
      expect(AccessLinkHistoryEntry(link: _usedLink(), holdsAccess: true).canRemoveAccess, isTrue);
    });

    // REQ-050: the access was already removed or replaced by a newer link: nothing to remove through this one
    test('should not allow removing when the link no longer holds the access', () {
      expect(AccessLinkHistoryEntry(link: _usedLink(), holdsAccess: false).canRemoveAccess, isFalse);
    });

    // REQ-050: an active, expired or canceled link created no access, so there is nothing to remove through it
    test('should not allow removing through an unused link', () {
      final unused = [
        _link(createdAt: DateTime.now()),
        _link(createdAt: DateTime.utc(2020)),
        _link(revokedAt: DateTime.utc(2026, 12, 3, 12)),
      ];

      for (final link in unused) {
        expect(AccessLinkHistoryEntry(link: link, holdsAccess: true).canRemoveAccess, isFalse);
      }
    });

    // REQ-050: two readings of the same link are the same entry
    test('should compare entries by value', () {
      final entry = AccessLinkHistoryEntry(link: _usedLink(), holdsAccess: true);
      final same = AccessLinkHistoryEntry(link: _usedLink(), holdsAccess: true);

      expect(entry, same);
      expect(entry.hashCode, same.hashCode);
      expect(entry, isNot(AccessLinkHistoryEntry(link: _usedLink(), holdsAccess: false)));
      expect(entry, isNot(AccessLinkHistoryEntry(link: _link(), holdsAccess: true)));
    });
  });

  group('AccessRemovalOutcome', () {
    // REQ-050: the answer of the database when the access is removed is read by enum
    test('should read the removal outcome from the database text', () {
      expect(AccessRemovalOutcome.fromApi('removed'), AccessRemovalOutcome.removed);
      expect(AccessRemovalOutcome.fromApi('no_access'), AccessRemovalOutcome.noAccess);
      expect(AccessRemovalOutcome.removed.apiValue, 'removed');
      expect(AccessRemovalOutcome.noAccess.apiValue, 'no_access');
      expect(() => AccessRemovalOutcome.fromApi('x'), throwsFormatException);
    });
  });
}
