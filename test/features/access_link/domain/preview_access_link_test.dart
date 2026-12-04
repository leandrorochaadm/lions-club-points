import 'package:flutter_test/flutter_test.dart';
import 'package:lions_club_points/core/error/failures.dart';
import 'package:lions_club_points/core/error/result.dart';
import 'package:lions_club_points/features/access_link/domain/entities/access_link_status.dart';
import 'package:lions_club_points/features/access_link/domain/usecases/preview_access_link.dart';

import '../../../helpers/access_link_preview_fakes.dart';

void main() {
  group('PreviewAccessLink', () {
    late FakeAccessLinkPreviewRepository repository;
    late PreviewAccessLink previewAccessLink;

    setUp(() {
      repository = FakeAccessLinkPreviewRepository();
      previewAccessLink = PreviewAccessLink(repository);
    });

    // REQ-017: an active link asks for WhatsApp and password
    test('should ask for the data when the link is active', () async {
      expect(await previewAccessLink('tok'), const Result<bool>.success(true));
      expect(repository.calls, ['tok']);
    });

    // REQ-017: a link already used, expired or canceled does not ask for WhatsApp nor password
    test('should not ask for the data when the link is used, expired or revoked', () async {
      for (final status in [AccessLinkStatus.used, AccessLinkStatus.expired, AccessLinkStatus.revoked]) {
        repository.result = Result.success(status);

        expect(await previewAccessLink('tok'), const Result<bool>.success(false), reason: status.name);
      }
    });

    // REQ-017: an unknown link does not ask for WhatsApp nor password
    test('should not ask for the data when the link is unknown', () async {
      repository.result = const Result.success(null);

      expect(await previewAccessLink('tok'), const Result<bool>.success(false));
      expect(repository.calls, ['tok']);
    });

    // REQ-017: an address without a token does not ask for the data and does not query the link
    test('should not call the repository when the token is empty', () async {
      expect(await previewAccessLink(''), const Result<bool>.success(false));
      expect(repository.calls, isEmpty);
    });

    // REQ-017: no internet while checking the link: the failure is passed on
    test('should pass the failure on', () async {
      repository.result = const Result.failure(NetworkFailure());

      expect(await previewAccessLink('tok'), const Failed<bool>(NetworkFailure()));
    });
  });
}
