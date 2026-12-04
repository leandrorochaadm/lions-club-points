import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_history_entry.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_removal_error.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_removal_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/remove_member_access.dart';

import '../../../helpers/access_link_history_fakes.dart';

AccessLinkHistoryEntry _entry({bool holdsAccess = true}) => AccessLinkHistoryEntry(
  link: AccessLink(
    id: 'l-used',
    clubId: 'club-modelo',
    memberId: 'm-joao',
    createdAt: DateTime.utc(2026, 12, 3, 11),
    usedAt: DateTime.utc(2026, 12, 3, 12),
    usedWhatsApp: '69977770009',
  ),
  holdsAccess: holdsAccess,
);

void main() {
  group('RemoveMemberAccess', () {
    late FakeAccessLinkHistoryRepository repository;
    late RemoveMemberAccess removeMemberAccess;

    setUp(() {
      repository = FakeAccessLinkHistoryRepository();
      removeMemberAccess = RemoveMemberAccess(repository);
    });

    // REQ-050: the board removes the access created by João's link: it is removed once
    test('should remove the access held by the link', () async {
      final result = await removeMemberAccess(_entry());

      expect(result, const Success<AccessRemovalError?>(null));
      expect(repository.removed, ['l-used']);
    });

    // REQ-050: a link that holds no access is refused without asking the server
    test('should refuse without calling the repository when there is no access', () async {
      final result = await removeMemberAccess(_entry(holdsAccess: false));

      expect(result, const Success<AccessRemovalError?>(AccessRemovalError.noAccess));
      expect(repository.removed, isEmpty);
    });

    // REQ-050: the access was removed or replaced in the meantime: the server says there is none
    test('should refuse when the server says there is no access', () async {
      repository.removeResult = const Result.success(AccessRemovalOutcome.noAccess);

      final result = await removeMemberAccess(_entry());

      expect(result, const Success<AccessRemovalError?>(AccessRemovalError.noAccess));
      expect(repository.removed, ['l-used']);
    });

    // REQ-050: without internet the failure reaches whoever asked
    test('should pass the failure on', () async {
      repository.removeResult = const Result.failure(NetworkFailure());

      final result = await removeMemberAccess(_entry());

      expect(result, const Failed<AccessRemovalError?>(NetworkFailure()));
    });
  });
}
