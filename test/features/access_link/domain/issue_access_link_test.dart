import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/issued_access_link.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/issue_access_link.dart';

import '../../../helpers/access_link_fakes.dart';

void main() {
  group('IssueAccessLink', () {
    late FakeAccessLinkRepository repository;
    late IssueAccessLink issueAccessLink;

    setUp(() {
      repository = FakeAccessLinkRepository();
      issueAccessLink = IssueAccessLink(repository);
    });

    // REQ-047: João Silva calls saying his name already exists and the board issues his link: 1 active link of João
    test('should return the active link of João when the board issues it', () async {
      final result = await issueAccessLink('m-joao');

      expect(repository.issued, ['m-joao']);
      final issued = result.valueOrNull!;
      expect(issued.link.memberId, 'm-joao');
      expect(issued.link.usedAt, isNull);
      expect(issued.link.revokedAt, isNull);
      expect(issued.token, 'tok-joao');
    });

    // REQ-047: without internet the link is not issued and the failure reaches the caller
    test('should return the failure when the repository fails', () async {
      repository.issueResult = const Result.failure(NetworkFailure());

      final result = await issueAccessLink('m-joao');

      expect(result, const Failed<IssuedAccessLink>(NetworkFailure()));
      expect(result.failureOrNull!.message, 'Não foi possível conectar. Verifique sua internet e tente de novo.');
      expect(repository.issued, ['m-joao']);
    });
  });
}
