import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_revoke_error.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_revoke_outcome.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/revoke_access_link.dart';

import '../../../helpers/access_link_revocation_fakes.dart';

void main() {
  // Issued at 10:00 of 03/12 in Brasília (13:00 UTC).
  AccessLink link({DateTime? usedAt}) => AccessLink(
    id: 'l1',
    clubId: 'club-modelo',
    memberId: 'm-joao',
    createdAt: DateTime.utc(2026, 12, 3, 13),
    usedAt: usedAt,
  );
  final now = DateTime.utc(2026, 12, 3, 13, 5);

  group('RevokeAccessLink', () {
    late FakeAccessLinkRevocationRepository repository;
    late RevokeAccessLink revoke;

    setUp(() {
      repository = FakeAccessLinkRevocationRepository();
      revoke = RevokeAccessLink(repository);
    });

    // REQ-049: João's link sent to the group by mistake, active, and the board cancels it: link canceled
    test('should revoke an active link', () async {
      final result = await revoke(link(), now);

      expect(repository.revoked, ['l1']);
      expect(result, const Success<AccessLinkRevokeError?>(null));
    });

    // REQ-049: João's link already used is refused without asking the server
    test('should refuse a used link without calling the repository', () async {
      final result = await revoke(link(usedAt: DateTime.utc(2026, 12, 3, 13, 2)), now);

      expect(repository.revoked, isEmpty);
      expect(result, const Success<AccessLinkRevokeError?>(AccessLinkRevokeError.notActive));
    });

    // REQ-049: the link was used or expired in the meantime: the server says it is no longer active
    test('should refuse when the server says the link is no longer active', () async {
      repository.result = const Result.success(AccessLinkRevokeOutcome.notActive);

      final result = await revoke(link(), now);

      expect(repository.revoked, ['l1']);
      expect(result, const Success<AccessLinkRevokeError?>(AccessLinkRevokeError.notActive));
    });

    // REQ-049: without internet or with a server error the failure is passed on
    test('should pass the failure on', () async {
      repository.result = const Result.failure(NetworkFailure());

      final result = await revoke(link(), now);

      expect(result, const Failed<AccessLinkRevokeError?>(NetworkFailure()));
    });
  });
}
